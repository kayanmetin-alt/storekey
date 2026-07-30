package com.sifrekutusu.sfr.data.secure

import android.content.Context
import android.util.Base64
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey
import com.sifrekutusu.sfr.data.crypto.VaultEnvelope
import org.json.JSONObject

class SecureStore(context: Context) {
    private val prefsName = "secure_store"
    private val keyEnvelope = "com.sifrekutusu.vault.envelope.v2"
    private val keyVaultCache = "com.sifrekutusu.vault.keycache"
    /** Legacy plaintext password — cleared after Faz B migration */
    private val keyUserPassword = "com.sifrekutusu.auth.userpass"

    private val prefs = run {
        val masterKey = MasterKey.Builder(context)
            .setKeyScheme(MasterKey.KeyScheme.AES256_GCM)
            .build()

        EncryptedSharedPreferences.create(
            context,
            prefsName,
            masterKey,
            EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
            EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
        )
    }

    /** Synchronous commit — required before destroying legacy Keystore material. */
    fun saveEnvelope(envelope: VaultEnvelope) {
        val json = JSONObject()
            .put("version", envelope.version)
            .put("iterations", envelope.iterations)
            .put("passwordSaltB64", envelope.passwordSaltB64)
            .put("recoverySaltB64", envelope.recoverySaltB64)
            .put("wrappedVaultKeyPasswordB64", envelope.wrappedVaultKeyPasswordB64)
            .put("wrappedVaultKeyRecoveryB64", envelope.wrappedVaultKeyRecoveryB64)
            .toString()
        val ok = prefs.edit().putString(keyEnvelope, json).commit()
        check(ok) { "Failed to persist vault envelope" }
    }

    fun loadEnvelope(): VaultEnvelope? {
        val raw = prefs.getString(keyEnvelope, null) ?: return null
        return try {
            val o = JSONObject(raw)
            VaultEnvelope(
                version = o.optInt("version", VaultEnvelope.CURRENT_VERSION),
                iterations = o.getInt("iterations"),
                passwordSaltB64 = o.getString("passwordSaltB64"),
                recoverySaltB64 = o.getString("recoverySaltB64"),
                wrappedVaultKeyPasswordB64 = o.getString("wrappedVaultKeyPasswordB64"),
                wrappedVaultKeyRecoveryB64 = o.getString("wrappedVaultKeyRecoveryB64"),
            )
        } catch (_: Throwable) {
            null
        }
    }

    fun hasEnvelope(): Boolean = loadEnvelope() != null

    fun cacheVaultKey(raw: ByteArray) {
        val ok = prefs.edit()
            .putString(keyVaultCache, Base64.encodeToString(raw, Base64.NO_WRAP))
            .commit()
        check(ok) { "Failed to cache vault key" }
    }

    fun loadCachedVaultKey(): ByteArray? {
        val b64 = prefs.getString(keyVaultCache, null) ?: return null
        return Base64.decode(b64, Base64.NO_WRAP)
    }

    fun hasCachedVaultKey(): Boolean = !prefs.getString(keyVaultCache, null).isNullOrEmpty()

    fun getLegacyUserPasswordOrNull(): String? = prefs.getString(keyUserPassword, null)

    fun clearLegacyUserPassword() {
        prefs.edit().remove(keyUserPassword).apply()
    }

    fun hasVaultMaterial(): Boolean =
        hasEnvelope() || !getLegacyUserPasswordOrNull().isNullOrEmpty()

    fun reset() {
        prefs.edit().clear().apply()
    }
}
