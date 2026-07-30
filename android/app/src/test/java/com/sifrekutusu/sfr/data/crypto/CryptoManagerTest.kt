package com.sifrekutusu.sfr.data.crypto

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.charset.StandardCharsets

class CryptoManagerTest {
    private val crypto = CryptoManager()

    @Test
    fun pbkdf2_isDeterministic() {
        val salt = "0123456789abcdef".toByteArray(StandardCharsets.UTF_8)
        val a = crypto.pbkdf2("Aa1bbbbb".toCharArray(), salt, 1000)
        val b = crypto.pbkdf2("Aa1bbbbb".toCharArray(), salt, 1000)
        assertTrue(a.encoded.contentEquals(b.encoded))
    }

    @Test
    fun wrapUnwrap_roundtrip() {
        val vault = crypto.generateVaultKey()
        val salt = crypto.randomSalt()
        val kek = crypto.pbkdf2("Aa1bbbbb".toCharArray(), salt, 1000)
        val wrapped = crypto.wrapKey(vault, kek)
        val opened = crypto.unwrapKey(wrapped, kek)
        assertTrue(vault.encoded.contentEquals(opened.encoded))
    }

    @Test
    fun envelope_unlockWithPassword() {
        val vault = crypto.generateVaultKey()
        val envelope = crypto.createEnvelope("Aa1bbbbb", "my-answer", vault)
        val unlocked = crypto.unlockWithPassword(envelope, "Aa1bbbbb")
        assertTrue(vault.encoded.contentEquals(unlocked.encoded))
    }

    @Test
    fun wrongPassword_failsUnwrap() {
        val vault = crypto.generateVaultKey()
        val envelope = crypto.createEnvelope("Aa1bbbbb", "ans", vault)
        var failed = false
        try {
            crypto.unlockWithPassword(envelope, "Wrong1aa")
        } catch (_: Throwable) {
            failed = true
        }
        assertTrue(failed)
    }

    @Test
    fun session_clearedBlocksEncrypt() {
        val vault = crypto.generateVaultKey()
        crypto.setSessionKey(vault)
        val cipher = crypto.encrypt("secret")
        assertNotEquals("secret", cipher)
        crypto.clearSession()
        assertFalse(crypto.hasSession())
        var failed = false
        try {
            crypto.decrypt(cipher)
        } catch (_: Throwable) {
            failed = true
        }
        assertTrue(failed)
    }

    @Test
    fun recoveryRewrap_keepsVaultKey() {
        val vault = crypto.generateVaultKey()
        val envelope = crypto.createEnvelope("Aa1bbbbb", "ans", vault)
        val viaRecovery = crypto.unlockWithRecovery(envelope, "ans")
        val updated = crypto.rewrapPassword(envelope, viaRecovery, "Bb2ccccc")
        val viaNewPass = crypto.unlockWithPassword(updated, "Bb2ccccc")
        assertTrue(vault.encoded.contentEquals(viaNewPass.encoded))
        assertEquals(viaRecovery.encoded.toList(), viaNewPass.encoded.toList())
    }
}
