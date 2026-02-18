package com.sifrekutusu.sfr.data.settings

data class SettingsState(
    val installed: Boolean = false,

    // Security
    val useBiometric: Boolean = true,
    val securityLockEnabled: Boolean = false,
    val autoLockEnabled: Boolean = true,

    // Lockout
    val failedAttempts: Int = 0,
    val lockoutEndEpochSec: Long = 0L,

    // Recovery
    val recoveryQuestion: String = "",
    val recoveryAnswer: String = "",
    val recoveryFailedAttempts: Int = 0,
    val recoveryLockoutEndEpochSec: Long = 0L,

    // Display
    val keepOldPasswords: Boolean = false,
    val maskInList: Boolean = true,
)

