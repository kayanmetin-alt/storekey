package com.sifrekutusu.sfr

import android.content.Context
import com.sifrekutusu.sfr.data.crypto.CryptoManager
import com.sifrekutusu.sfr.data.crypto.LegacyKeystoreCrypto
import com.sifrekutusu.sfr.data.crypto.VaultAuth
import com.sifrekutusu.sfr.data.db.AppDatabase
import com.sifrekutusu.sfr.data.repo.VaultRepository
import com.sifrekutusu.sfr.data.secure.SecureStore
import com.sifrekutusu.sfr.data.settings.SettingsRepository
import com.sifrekutusu.sfr.util.ClipboardGuard

class AppContainer(context: Context) {
    private val appContext = context.applicationContext

    val cryptoManager: CryptoManager by lazy { CryptoManager() }
    val legacyKeystoreCrypto: LegacyKeystoreCrypto by lazy { LegacyKeystoreCrypto() }
    val secureStore: SecureStore by lazy { SecureStore(appContext) }
    val settingsRepository: SettingsRepository by lazy { SettingsRepository(appContext) }
    val clipboardGuard: ClipboardGuard by lazy { ClipboardGuard(appContext) }

    val database: AppDatabase by lazy { AppDatabase.create(appContext) }
    val vaultRepository: VaultRepository by lazy {
        VaultRepository(
            passwordDao = database.passwordDao(),
            cryptoManager = cryptoManager,
        )
    }

    val vaultAuth: VaultAuth by lazy {
        VaultAuth(
            crypto = cryptoManager,
            legacyKeystore = legacyKeystoreCrypto,
            secureStore = secureStore,
            passwordDao = database.passwordDao(),
            settingsRepository = settingsRepository,
        )
    }
}
