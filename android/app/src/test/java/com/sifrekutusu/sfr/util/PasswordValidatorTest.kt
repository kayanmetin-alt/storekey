package com.sifrekutusu.sfr.util

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Mirrors iOS PasswordValidator matrix (implementer-ios-d):
 * short, missing upper/lower/digit, match/mismatch, valid Aa1bbbbb.
 *
 * REQUIRE_SPECIAL is false (parity with iOS requireSpecialChars).
 */
class PasswordValidatorTest {

    @Test
    fun valid_Aa1bbbbb_passes() {
        val result = PasswordValidator.validate("Aa1bbbbb")
        assertTrue(result.isValid)
        assertTrue(result.errors.isEmpty())
    }

    @Test
    fun tooShort_fails() {
        val result = PasswordValidator.validate("Aa1bbbb") // 7 chars
        assertFalse(result.isValid)
        assertTrue(result.errors.any { it.contains("en az") })
    }

    @Test
    fun missingUppercase_fails() {
        val result = PasswordValidator.validate("aa1bbbbb")
        assertFalse(result.isValid)
        assertTrue(result.errors.any { it.contains("büyük harf") })
    }

    @Test
    fun missingLowercase_fails() {
        val result = PasswordValidator.validate("AA1BBBBB")
        assertFalse(result.isValid)
        assertTrue(result.errors.any { it.contains("küçük harf") })
    }

    @Test
    fun missingDigit_fails() {
        val result = PasswordValidator.validate("Aabbbbbb")
        assertFalse(result.isValid)
        assertTrue(result.errors.any { it.contains("rakam") })
    }

    @Test
    fun tooLong_fails() {
        val longPw = "Aa1" + "b".repeat(AppConstants.MAX_PASSWORD_LENGTH) // > 64
        val result = PasswordValidator.validate(longPw)
        assertFalse(result.isValid)
        assertTrue(result.errors.any { it.contains("en fazla") })
    }

    @Test
    fun specialChar_notRequired_whenAbsent() {
        // Parity: REQUIRE_SPECIAL / requireSpecialChars == false
        val result = PasswordValidator.validate("Aa1bbbbb")
        assertTrue(result.isValid)
        assertFalse(result.errors.any { it.contains("özel karakter") })
    }

    @Test
    fun validateSetup_match_valid() {
        val result = PasswordValidator.validateSetup("Aa1bbbbb", "Aa1bbbbb")
        assertTrue(result.isValid)
        assertTrue(result.errors.isEmpty())
    }

    @Test
    fun validateSetup_mismatch_fails() {
        val result = PasswordValidator.validateSetup("Aa1bbbbb", "Aa1bbbbc")
        assertFalse(result.isValid)
        assertTrue(result.errors.any { it.contains("eşleşmiyor") })
    }

    @Test
    fun validateSetup_mismatch_and_short_collectsBoth() {
        val result = PasswordValidator.validateSetup("Aa1", "Xx9")
        assertFalse(result.isValid)
        assertTrue(result.errors.any { it.contains("en az") })
        assertTrue(result.errors.any { it.contains("eşleşmiyor") })
        assertTrue(result.errors.size >= 2)
    }

    @Test
    fun errorMessage_joinsWithNewlines() {
        val result = PasswordValidator.validate("short")
        assertFalse(result.isValid)
        val msg = result.errorMessage
        assertTrue(msg != null)
        assertEquals(result.errors.joinToString("\n"), msg)
    }
}
