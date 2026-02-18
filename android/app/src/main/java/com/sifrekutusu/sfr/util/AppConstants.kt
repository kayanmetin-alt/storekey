package com.sifrekutusu.sfr.util

object AppConstants {
    // Password
    const val MIN_PASSWORD_LENGTH = 8
    const val MAX_PASSWORD_LENGTH = 64
    const val REQUIRE_UPPERCASE = true
    const val REQUIRE_LOWERCASE = true
    const val REQUIRE_NUMBERS = true
    const val REQUIRE_SPECIAL = false

    // Auto-lock / inactivity
    const val INACTIVITY_TIMEOUT_SEC = 60L

    // Lockout (login)
    const val MAX_FAILED_ATTEMPTS = 5
    const val LOCKOUT_DURATION_SEC = 30L

    // Recovery
    const val MAX_RECOVERY_ATTEMPTS = 3
    const val RECOVERY_LOCKOUT_BASE_SEC = 30L
}

