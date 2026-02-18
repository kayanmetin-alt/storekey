package com.sifrekutusu.sfr.util

data class PasswordValidationResult(
    val isValid: Boolean,
    val errors: List<String>,
) {
    val errorMessage: String? = if (isValid) null else errors.joinToString("\n")
}

object PasswordValidator {
    fun validate(password: String): PasswordValidationResult {
        val errors = mutableListOf<String>()

        if (password.length < AppConstants.MIN_PASSWORD_LENGTH) {
            errors += "Parola en az ${AppConstants.MIN_PASSWORD_LENGTH} karakter olmalı"
        }
        if (password.length > AppConstants.MAX_PASSWORD_LENGTH) {
            errors += "Parola en fazla ${AppConstants.MAX_PASSWORD_LENGTH} karakter olabilir"
        }

        if (AppConstants.REQUIRE_UPPERCASE && password.none { it.isUpperCase() }) {
            errors += "En az bir büyük harf gerekli"
        }
        if (AppConstants.REQUIRE_LOWERCASE && password.none { it.isLowerCase() }) {
            errors += "En az bir küçük harf gerekli"
        }
        if (AppConstants.REQUIRE_NUMBERS && password.none { it.isDigit() }) {
            errors += "En az bir rakam gerekli"
        }
        if (AppConstants.REQUIRE_SPECIAL && password.none { !it.isLetterOrDigit() && !it.isWhitespace() }) {
            errors += "En az bir özel karakter gerekli"
        }

        return PasswordValidationResult(errors.isEmpty(), errors)
    }

    fun validateSetup(password: String, confirmation: String): PasswordValidationResult {
        val errors = mutableListOf<String>()
        val base = validate(password)
        errors += base.errors
        if (password != confirmation) {
            errors += "Parolalar eşleşmiyor"
        }
        return PasswordValidationResult(errors.isEmpty(), errors)
    }
}

