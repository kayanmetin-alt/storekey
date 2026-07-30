package com.sifrekutusu.sfr.data.settings

import android.content.Context
import androidx.datastore.preferences.core.booleanPreferencesKey
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.intPreferencesKey
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

private val Context.settingsDataStore by preferencesDataStore(name = "settings")

class SettingsRepository(private val context: Context) {
    val settingsFlow: Flow<SettingsState> = context.settingsDataStore.data.map { p ->
        SettingsState(
            installed = p[Keys.installed] ?: false,
            useBiometric = p[Keys.useBiometric] ?: true,
            securityLockEnabled = p[Keys.securityLockEnabled] ?: true,
            autoLockEnabled = p[Keys.autoLockEnabled] ?: true,
            failedAttempts = p[Keys.failedAttempts] ?: 0,
            lockoutEndEpochSec = p[Keys.lockoutEndEpochSec] ?: 0L,
            recoveryQuestion = p[Keys.recoveryQuestion] ?: "",
            recoveryAnswer = p[Keys.recoveryAnswer] ?: "",
            recoveryFailedAttempts = p[Keys.recoveryFailedAttempts] ?: 0,
            recoveryLockoutEndEpochSec = p[Keys.recoveryLockoutEndEpochSec] ?: 0L,
            keepOldPasswords = p[Keys.keepOldPasswords] ?: false,
            maskInList = p[Keys.maskInList] ?: true,
        )
    }

    suspend fun setInstalled(value: Boolean) {
        context.settingsDataStore.edit { it[Keys.installed] = value }
    }

    /**
     * Atomic first-run setup write so mid-setup DataStore emissions never appear
     * as installed=false with recovery/lock already set (wipe race).
     */
    /**
     * Atomic setup. Recovery *answer* is NOT stored here (Faz B: wrapped in SecureStore envelope).
     */
    suspend fun completeSetup(
        recoveryQuestion: String,
        securityLockEnabled: Boolean = true,
    ) {
        context.settingsDataStore.edit {
            it[Keys.recoveryQuestion] = recoveryQuestion
            it[Keys.recoveryAnswer] = "" // secret lives in vault envelope wrap
            it[Keys.securityLockEnabled] = securityLockEnabled
            it[Keys.installed] = true
        }
    }

    suspend fun clearRecoveryAnswerSecret() {
        context.settingsDataStore.edit { it[Keys.recoveryAnswer] = "" }
    }

    suspend fun setUseBiometric(value: Boolean) {
        context.settingsDataStore.edit { it[Keys.useBiometric] = value }
    }

    suspend fun setSecurityLockEnabled(value: Boolean) {
        context.settingsDataStore.edit { it[Keys.securityLockEnabled] = value }
    }

    suspend fun setAutoLockEnabled(value: Boolean) {
        context.settingsDataStore.edit { it[Keys.autoLockEnabled] = value }
    }

    suspend fun setKeepOldPasswords(value: Boolean) {
        context.settingsDataStore.edit { it[Keys.keepOldPasswords] = value }
    }

    suspend fun setMaskInList(value: Boolean) {
        context.settingsDataStore.edit { it[Keys.maskInList] = value }
    }

    suspend fun setRecoveryQuestion(value: String) {
        context.settingsDataStore.edit { it[Keys.recoveryQuestion] = value }
    }

    suspend fun setRecoveryAnswer(value: String) {
        context.settingsDataStore.edit { it[Keys.recoveryAnswer] = value }
    }

    // MARK: - Lockout (Giriş)
    suspend fun resetLockoutCounters() {
        context.settingsDataStore.edit {
            it[Keys.failedAttempts] = 0
            it[Keys.lockoutEndEpochSec] = 0L
        }
    }

    suspend fun incrementFailedAttempts(nowEpochSec: Long, maxAttempts: Int, lockoutDurationSec: Long) {
        context.settingsDataStore.edit {
            val current = (it[Keys.failedAttempts] ?: 0) + 1
            it[Keys.failedAttempts] = current
            if (current >= maxAttempts) {
                it[Keys.lockoutEndEpochSec] = nowEpochSec + lockoutDurationSec
            }
        }
    }

    suspend fun normalizeLockoutIfExpired(nowEpochSec: Long) {
        context.settingsDataStore.edit {
            val end = it[Keys.lockoutEndEpochSec] ?: 0L
            val attempts = it[Keys.failedAttempts] ?: 0
            if (end != 0L && nowEpochSec >= end) {
                if (attempts > 0) it[Keys.failedAttempts] = 0
                it[Keys.lockoutEndEpochSec] = 0L
            }
        }
    }

    // MARK: - Lockout (Kurtarma)
    suspend fun resetRecoveryLockoutCounters() {
        context.settingsDataStore.edit {
            it[Keys.recoveryFailedAttempts] = 0
            it[Keys.recoveryLockoutEndEpochSec] = 0L
        }
    }

    /**
     * iOS mantığı:
     * kurtarmaYanlisSayisi += 1
     * cezaSuresi = (kurtarmaYanlisSayisi - 2) * base
     * cezaSuresi > 0 ise lockoutEnd = now + cezaSuresi
     */
    suspend fun incrementRecoveryAttempts(nowEpochSec: Long, baseDurationSec: Long) {
        context.settingsDataStore.edit {
            val current = (it[Keys.recoveryFailedAttempts] ?: 0) + 1
            it[Keys.recoveryFailedAttempts] = current
            val penalty = (current - 2).toLong() * baseDurationSec
            if (penalty > 0) {
                it[Keys.recoveryLockoutEndEpochSec] = nowEpochSec + penalty
            }
        }
    }

    suspend fun normalizeRecoveryLockoutIfExpired(nowEpochSec: Long) {
        context.settingsDataStore.edit {
            val end = it[Keys.recoveryLockoutEndEpochSec] ?: 0L
            if (end != 0L && nowEpochSec >= end) {
                it[Keys.recoveryLockoutEndEpochSec] = 0L
            }
        }
    }

    suspend fun clearAll() {
        context.settingsDataStore.edit { it.clear() }
    }

    private object Keys {
        val installed = booleanPreferencesKey("uygulamaKuruldu")
        val useBiometric = booleanPreferencesKey("faceIdKullan")
        val securityLockEnabled = booleanPreferencesKey("guvenlikKilidiAktif")
        val autoLockEnabled = booleanPreferencesKey("otomatikKilitAktif")

        val failedAttempts = intPreferencesKey("yanlisGirisSayisi")
        val lockoutEndEpochSec = longPreferencesKey("kilitBitisZamani")

        val recoveryQuestion = stringPreferencesKey("guvenlikSorusu")
        val recoveryAnswer = stringPreferencesKey("guvenlikCevabi")
        val recoveryFailedAttempts = intPreferencesKey("kurtarmaYanlisSayisi")
        val recoveryLockoutEndEpochSec = longPreferencesKey("kurtarmaKilitBitis")

        val keepOldPasswords = booleanPreferencesKey("eskiSifreleriSakla")
        val maskInList = booleanPreferencesKey("listedeGizli")
    }
}

