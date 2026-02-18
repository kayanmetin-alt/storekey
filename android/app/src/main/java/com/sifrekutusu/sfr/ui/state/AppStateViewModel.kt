package com.sifrekutusu.sfr.ui.state

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sifrekutusu.sfr.AppContainer
import com.sifrekutusu.sfr.data.settings.SettingsState
import com.sifrekutusu.sfr.util.AppConstants
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch

class AppStateViewModel(
    private val container: AppContainer,
) : ViewModel() {
    val settings: StateFlow<SettingsState> = container.settingsRepository
        .settingsFlow
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), SettingsState())

    private val _unlocked = MutableStateFlow(false)
    val unlocked: StateFlow<Boolean> = _unlocked.asStateFlow()

    private val _hasMasterPassword = MutableStateFlow(container.secureStore.hasUserPassword())
    val hasMasterPassword: StateFlow<Boolean> = _hasMasterPassword.asStateFlow()

    private val _lastInteractionMs = MutableStateFlow(System.currentTimeMillis())

    init {
        // Mirror iOS behavior: if app isn't installed, wipe secure material.
        viewModelScope.launch {
            settings.collect { s ->
                if (!s.installed) {
                    // Clear everything so Setup is always a clean slate.
                    container.secureStore.reset()
                    container.cryptoManager.reset()
                    container.vaultRepository.deleteAll()
                    _hasMasterPassword.value = false
                    lock()
                }
            }
        }

        // Inactivity auto-lock loop
        viewModelScope.launch {
            while (isActive) {
                delay(1_000)
                if (!_unlocked.value) continue
                if (!settings.value.autoLockEnabled) continue

                val elapsedSec = (System.currentTimeMillis() - _lastInteractionMs.value) / 1000
                if (elapsedSec >= AppConstants.INACTIVITY_TIMEOUT_SEC) {
                    lock()
                }
            }
        }
    }

    fun recordUserInteraction(nowMs: Long = System.currentTimeMillis()) {
        if (_unlocked.value && settings.value.autoLockEnabled) {
            _lastInteractionMs.value = nowMs
        }
    }

    fun refreshHasMasterPassword() {
        _hasMasterPassword.value = container.secureStore.hasUserPassword()
    }

    fun unlock() {
        _unlocked.value = true
        recordUserInteraction()
    }

    fun lock() {
        _unlocked.value = false
    }

    fun onAppBackgrounded() {
        if (settings.value.autoLockEnabled && _unlocked.value) {
            lock()
        }
    }
}

