package com.sifrekutusu.sfr.data.crypto

import com.sifrekutusu.sfr.data.db.PasswordDao
import com.sifrekutusu.sfr.data.db.PasswordRecord
import com.sifrekutusu.sfr.data.secure.SecureStore
import com.sifrekutusu.sfr.data.settings.SettingsRepository
import kotlinx.coroutines.flow.first
import javax.crypto.SecretKey
import javax.crypto.spec.SecretKeySpec

/**
 * Orchestrates Faz B vault create / unlock / rewrap / legacy Keystore migration.
 */
class VaultAuth(
    private val crypto: CryptoManager,
    private val legacyKeystore: LegacyKeystoreCrypto,
    private val secureStore: SecureStore,
    private val passwordDao: PasswordDao,
    private val settingsRepository: SettingsRepository,
) {
    fun hasVault(): Boolean =
        secureStore.hasEnvelope() ||
            secureStore.getLegacyUserPasswordOrNull() != null ||
            legacyKeystore.hasKey()

    fun hasCachedVaultKey(): Boolean = secureStore.hasCachedVaultKey()

    fun createVault(password: String, recoveryAnswer: String) {
        val vaultKey = crypto.generateVaultKey()
        val envelope = crypto.createEnvelope(password, recoveryAnswer, vaultKey)
        secureStore.saveEnvelope(envelope)
        secureStore.cacheVaultKey(vaultKey.encoded)
        secureStore.clearLegacyUserPassword()
        crypto.setSessionKey(vaultKey)
    }

    /**
     * @return true if unlocked
     */
    suspend fun unlockWithPassword(password: String): Boolean {
        val envelope = secureStore.loadEnvelope()
        if (envelope != null) {
            return try {
                val key = crypto.unlockWithPassword(envelope, password)
                crypto.setSessionKey(key)
                // Resume interrupted Keystore→v2 migration if Keystore still present.
                if (legacyKeystore.hasKey()) {
                    finishLegacyKeystoreMigration(key)
                }
                secureStore.cacheVaultKey(key.encoded)
                true
            } catch (_: Throwable) {
                crypto.clearSession()
                false
            }
        }

        // Legacy: plaintext password gate + Keystore ciphertext
        val legacyPass = secureStore.getLegacyUserPasswordOrNull()
        if (legacyPass == null || legacyPass != password) return false

        val existingRows = passwordDao.getAllIncludingDeleted()
        if (!legacyKeystore.hasKey()) {
            // Only create a fresh empty v2 vault when there is truly no ciphertext.
            if (existingRows.isNotEmpty()) return false
            val settings = settingsRepository.settingsFlow.first()
            val answer = settings.recoveryAnswer.ifEmpty { password }
            createVault(password, answer)
            settingsRepository.clearRecoveryAnswerSecret()
            return true
        }

        return try {
            migrateFromLegacyKeystore(password, existingRows)
            true
        } catch (_: Throwable) {
            crypto.clearSession()
            false
        }
    }

    /**
     * Biometric / cached unlock. Resumes unfinished Keystore→v2 migration when needed.
     */
    suspend fun unlockWithCachedKey(): Boolean {
        val raw = secureStore.loadCachedVaultKey() ?: return false
        return try {
            val key = SecretKeySpec(raw, "AES")
            crypto.setSessionKey(key)
            if (legacyKeystore.hasKey()) {
                finishLegacyKeystoreMigration(key)
            }
            true
        } catch (_: Throwable) {
            crypto.clearSession()
            false
        }
    }

    fun verifyPassword(password: String): Boolean {
        val envelope = secureStore.loadEnvelope() ?: return secureStore.getLegacyUserPasswordOrNull() == password
        return try {
            crypto.unlockWithPassword(envelope, password)
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun verifyRecoveryAnswer(answer: String): Boolean {
        val envelope = secureStore.loadEnvelope()
        if (envelope != null) {
            return try {
                crypto.unlockWithRecovery(envelope, answer)
                true
            } catch (_: Throwable) {
                false
            }
        }
        // Blocking read not available synchronously — legacy check via cached settings not here
        return false
    }

    suspend fun verifyRecoveryAnswerSuspend(answer: String): Boolean {
        // Do not green-light on legacy DataStore answer — reset requires envelope unwrap.
        return verifyRecoveryAnswer(answer)
    }

    fun changePassword(oldPassword: String, newPassword: String): Boolean {
        val envelope = secureStore.loadEnvelope() ?: return false
        return try {
            val vaultKey = crypto.unlockWithPassword(envelope, oldPassword)
            val updated = crypto.rewrapPassword(envelope, vaultKey, newPassword)
            secureStore.saveEnvelope(updated)
            secureStore.cacheVaultKey(vaultKey.encoded)
            crypto.setSessionKey(vaultKey)
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun resetPasswordWithRecovery(answer: String, newPassword: String): Boolean {
        val envelope = secureStore.loadEnvelope() ?: return false
        return try {
            val vaultKey = crypto.unlockWithRecovery(envelope, answer)
            val updated = crypto.rewrapPassword(envelope, vaultKey, newPassword)
            secureStore.saveEnvelope(updated)
            secureStore.cacheVaultKey(vaultKey.encoded)
            crypto.setSessionKey(vaultKey)
            true
        } catch (_: Throwable) {
            false
        }
    }

    fun lock() {
        crypto.clearSession()
    }

    fun wipeCrypto() {
        crypto.clearSession()
        crypto.reset()
        legacyKeystore.reset()
        secureStore.reset()
    }

    /**
     * Crash-safe order:
     * 1) Decrypt with Keystore into memory + encrypt under new vault key
     * 2) Persist envelope (commit) while Keystore still exists
     * 3) Write Room rows
     * 4) Only then delete Keystore / legacy password
     */
    private suspend fun migrateFromLegacyKeystore(
        password: String,
        all: List<PasswordRecord>,
    ) {
        val settings = settingsRepository.settingsFlow.first()
        val answer = settings.recoveryAnswer.ifEmpty { password }
        val vaultKey = crypto.generateVaultKey()

        val prepared = reencryptFromKeystore(all, vaultKey)

        val envelope = crypto.createEnvelope(password, answer, vaultKey)
        // Persist envelope while Keystore still exists so resume can finish after a crash.
        // Cache vault key only after Room rewrite succeeds (avoids biometric opening a half-migrated vault).
        secureStore.saveEnvelope(envelope)

        passwordDao.updateAll(prepared)

        secureStore.clearLegacyUserPassword()
        settingsRepository.clearRecoveryAnswerSecret()
        legacyKeystore.reset()
        crypto.setSessionKey(vaultKey)
        secureStore.cacheVaultKey(vaultKey.encoded)
    }

    /** Resume after envelope was committed but Room/Keystore cleanup did not finish. */
    private suspend fun finishLegacyKeystoreMigration(vaultKey: SecretKey) {
        val all = passwordDao.getAllIncludingDeleted()
        val prepared = reencryptFromKeystore(all, vaultKey)
        passwordDao.updateAll(prepared)
        secureStore.clearLegacyUserPassword()
        settingsRepository.clearRecoveryAnswerSecret()
        legacyKeystore.reset()
    }

    private fun reencryptFromKeystore(
        all: List<PasswordRecord>,
        vaultKey: SecretKey,
    ): List<PasswordRecord> {
        return all.map { record ->
            val plain = try {
                legacyKeystore.decrypt(record.encryptedData)
            } catch (_: Throwable) {
                // Already under vault key from a partial prior pass — verify by decrypting with vaultKey
                crypto.decryptWithKey(record.encryptedData, vaultKey)
                return@map record
            }
            val newEnc = crypto.encryptWithKey(plain, vaultKey)
            val newPast = record.pastEncrypted.map { old ->
                try {
                    crypto.encryptWithKey(legacyKeystore.decrypt(old), vaultKey)
                } catch (_: Throwable) {
                    // Already under vault key — verify before keeping
                    crypto.decryptWithKey(old, vaultKey)
                    old
                }
            }
            record.copy(encryptedData = newEnc, pastEncrypted = newPast)
        }
    }
}
