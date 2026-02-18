package com.sifrekutusu.sfr.data.secure

import android.content.Context
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey

class SecureStore(context: Context) {
    private val prefsName = "secure_store"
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

    fun saveUserPassword(password: String) {
        prefs.edit().putString(keyUserPassword, password).apply()
    }

    fun getUserPasswordOrNull(): String? {
        return prefs.getString(keyUserPassword, null)
    }

    fun hasUserPassword(): Boolean = !getUserPasswordOrNull().isNullOrEmpty()

    fun reset() {
        prefs.edit().clear().apply()
    }
}

