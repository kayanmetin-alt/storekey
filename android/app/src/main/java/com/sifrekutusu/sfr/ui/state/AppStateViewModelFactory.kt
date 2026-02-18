package com.sifrekutusu.sfr.ui.state

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import com.sifrekutusu.sfr.AppContainer

class AppStateViewModelFactory(
    private val container: AppContainer,
) : ViewModelProvider.Factory {
    @Suppress("UNCHECKED_CAST")
    override fun <T : ViewModel> create(modelClass: Class<T>): T {
        if (modelClass.isAssignableFrom(AppStateViewModel::class.java)) {
            return AppStateViewModel(container) as T
        }
        throw IllegalArgumentException("Unknown ViewModel class")
    }
}

