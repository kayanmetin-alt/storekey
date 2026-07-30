package com.sifrekutusu.sfr.data.crypto

import java.nio.ByteBuffer
import java.nio.charset.StandardCharsets
import java.security.SecureRandom
import java.util.Base64
import javax.crypto.Cipher
import javax.crypto.SecretKey
import javax.crypto.SecretKeyFactory
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.PBEKeySpec
import javax.crypto.spec.SecretKeySpec

/**
 * Faz B: random vault key + PBKDF2 wrap. Session key cleared on lock.
 * Legacy Keystore path removed for new data; one-shot migrate via [migrateFromLegacyKeystore].
 */
class CryptoManager {
    @Volatile
    private var sessionKey: SecretKey? = null

    fun clearSession() {
        sessionKey = null
    }

    fun hasSession(): Boolean = sessionKey != null

    fun setSessionKey(key: SecretKey) {
        sessionKey = key
    }

    fun getSessionKeyOrThrow(): SecretKey =
        sessionKey ?: error("Vault locked — no session key")

    fun generateVaultKey(): SecretKey {
        val bytes = ByteArray(KEY_SIZE_BYTES)
        SecureRandom().nextBytes(bytes)
        return SecretKeySpec(bytes, "AES")
    }

    fun randomSalt(): ByteArray {
        val salt = ByteArray(SALT_LENGTH)
        SecureRandom().nextBytes(salt)
        return salt
    }

    fun pbkdf2(password: CharArray, salt: ByteArray, iterations: Int): SecretKey {
        val spec = PBEKeySpec(password, salt, iterations, KEY_SIZE_BYTES * 8)
        return try {
            val factory = SecretKeyFactory.getInstance("PBKDF2WithHmacSHA256")
            SecretKeySpec(factory.generateSecret(spec).encoded, "AES")
        } finally {
            spec.clearPassword()
        }
    }

    fun wrapKey(vaultKey: SecretKey, kek: SecretKey): ByteArray =
        encryptRaw(vaultKey.encoded, kek)

    fun unwrapKey(wrapped: ByteArray, kek: SecretKey): SecretKey {
        val raw = decryptRaw(wrapped, kek)
        return SecretKeySpec(raw, "AES")
    }

    fun encrypt(plainText: String): String {
        val key = getSessionKeyOrThrow()
        val combined = encryptRaw(plainText.toByteArray(StandardCharsets.UTF_8), key)
        return Base64.getEncoder().encodeToString(combined)
    }

    fun decrypt(base64Combined: String): String {
        val key = getSessionKeyOrThrow()
        val combined = Base64.getDecoder().decode(base64Combined)
        val plain = decryptRaw(combined, key)
        return String(plain, StandardCharsets.UTF_8)
    }

    fun encryptWithKey(plainText: String, key: SecretKey): String {
        val combined = encryptRaw(plainText.toByteArray(StandardCharsets.UTF_8), key)
        return Base64.getEncoder().encodeToString(combined)
    }

    fun decryptWithKey(base64Combined: String, key: SecretKey): String {
        val combined = Base64.getDecoder().decode(base64Combined)
        val plain = decryptRaw(combined, key)
        return String(plain, StandardCharsets.UTF_8)
    }

    fun createEnvelope(password: String, recoveryAnswer: String, vaultKey: SecretKey): VaultEnvelope {
        val iterations = PBKDF2_ITERATIONS
        val passwordSalt = randomSalt()
        val recoverySalt = randomSalt()
        val pwKek = pbkdf2(password.toCharArray(), passwordSalt, iterations)
        val recKek = pbkdf2(recoveryAnswer.toCharArray(), recoverySalt, iterations)
        return VaultEnvelope(
            iterations = iterations,
            passwordSaltB64 = b64(passwordSalt),
            recoverySaltB64 = b64(recoverySalt),
            wrappedVaultKeyPasswordB64 = b64(wrapKey(vaultKey, pwKek)),
            wrappedVaultKeyRecoveryB64 = b64(wrapKey(vaultKey, recKek)),
        )
    }

    fun unlockWithPassword(envelope: VaultEnvelope, password: String): SecretKey {
        val salt = fromB64(envelope.passwordSaltB64)
        val kek = pbkdf2(password.toCharArray(), salt, envelope.iterations)
        return unwrapKey(fromB64(envelope.wrappedVaultKeyPasswordB64), kek)
    }

    fun unlockWithRecovery(envelope: VaultEnvelope, answer: String): SecretKey {
        val salt = fromB64(envelope.recoverySaltB64)
        val kek = pbkdf2(answer.toCharArray(), salt, envelope.iterations)
        return unwrapKey(fromB64(envelope.wrappedVaultKeyRecoveryB64), kek)
    }

    fun rewrapPassword(envelope: VaultEnvelope, vaultKey: SecretKey, newPassword: String): VaultEnvelope {
        val newSalt = randomSalt()
        val kek = pbkdf2(newPassword.toCharArray(), newSalt, envelope.iterations)
        return envelope.copy(
            passwordSaltB64 = b64(newSalt),
            wrappedVaultKeyPasswordB64 = b64(wrapKey(vaultKey, kek)),
        )
    }

    /** Legacy Keystore AES key — used only for one-shot migration. */
    fun reset() {
        clearSession()
    }

    private fun encryptRaw(plain: ByteArray, key: SecretKey): ByteArray {
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.ENCRYPT_MODE, key)
        val iv = cipher.iv
        val cipherText = cipher.doFinal(plain)
        return ByteBuffer.allocate(iv.size + cipherText.size).put(iv).put(cipherText).array()
    }

    private fun decryptRaw(combined: ByteArray, key: SecretKey): ByteArray {
        require(combined.size > GCM_IV_LENGTH) { "Invalid encrypted payload" }
        val iv = combined.copyOfRange(0, GCM_IV_LENGTH)
        val cipherText = combined.copyOfRange(GCM_IV_LENGTH, combined.size)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(GCM_TAG_LENGTH_BITS, iv))
        return cipher.doFinal(cipherText)
    }

    private fun b64(bytes: ByteArray): String = Base64.getEncoder().encodeToString(bytes)
    private fun fromB64(value: String): ByteArray = Base64.getDecoder().decode(value)

    companion object {
        private const val TRANSFORMATION = "AES/GCM/NoPadding"
        private const val GCM_IV_LENGTH = 12
        private const val GCM_TAG_LENGTH_BITS = 128
        private const val KEY_SIZE_BYTES = 32
        private const val SALT_LENGTH = 16
        const val PBKDF2_ITERATIONS = 210_000
    }
}
