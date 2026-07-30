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

    // Clipboard
    const val CLIPBOARD_CLEAR_DELAY_MS = 60_000L

    // Soft-delete / recycle bin
    const val RECYCLE_BIN_RETENTION_MS = 30L * 24 * 60 * 60 * 1000
}

