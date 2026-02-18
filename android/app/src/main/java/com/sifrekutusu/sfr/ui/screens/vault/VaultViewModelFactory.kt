package com.sifrekutusu.sfr.ui.screens.vault

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import com.sifrekutusu.sfr.AppContainer

class VaultViewModelFactory(
    private val container: AppContainer,
) : ViewModelProvider.Factory {
    @Suppress("UNCHECKED_CAST")
    override fun <T : ViewModel> create(modelClass: Class<T>): T {
        if (modelClass.isAssignableFrom(VaultViewModel::class.java)) {
            return VaultViewModel(
                vaultRepository = container.vaultRepository,
                settingsRepository = container.settingsRepository,
            ) as T
        }
        throw IllegalArgumentException("Unknown ViewModel class")
    }
}

