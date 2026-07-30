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
    /**
     * Null until the first real DataStore emission.
     * Never use a fake [SettingsState] placeholder here — its `installed=false`
     * default previously triggered a wipe of secure material on cold start.
     */
    val settings: StateFlow<SettingsState?> = container.settingsRepository
        .settingsFlow
        .stateIn(viewModelScope, SharingStarted.Eagerly, null)

    private val _unlocked = MutableStateFlow(false)
    val unlocked: StateFlow<Boolean> = _unlocked.asStateFlow()

    private val _hasMasterPassword = MutableStateFlow(container.vaultAuth.hasVault())
    val hasMasterPassword: StateFlow<Boolean> = _hasMasterPassword.asStateFlow()

    private val _lastInteractionMs = MutableStateFlow(System.currentTimeMillis())

    init {
        viewModelScope.launch {
            var previousInstalled: Boolean? = null
            container.settingsRepository.settingsFlow.collect { s ->
                val prev = previousInstalled
                previousInstalled = s.installed

                val shouldWipe = when (prev) {
                    null -> !s.installed
                    true -> !s.installed
                    false -> false
                }
                if (shouldWipe) {
                    container.vaultAuth.wipeCrypto()
                    container.vaultRepository.deleteAll()
                    _hasMasterPassword.value = false
                    lock()
                }
            }
        }

        viewModelScope.launch {
            while (isActive) {
                delay(1_000)
                if (!_unlocked.value) continue
                val s = settings.value ?: continue
                if (!s.autoLockEnabled) continue

                val elapsedSec = (System.currentTimeMillis() - _lastInteractionMs.value) / 1000
                if (elapsedSec >= AppConstants.INACTIVITY_TIMEOUT_SEC) {
                    lock()
                }
            }
        }
    }

    fun recordUserInteraction(nowMs: Long = System.currentTimeMillis()) {
        val s = settings.value
        if (_unlocked.value && s?.autoLockEnabled == true) {
            _lastInteractionMs.value = nowMs
        }
    }

    fun refreshHasMasterPassword() {
        _hasMasterPassword.value = container.vaultAuth.hasVault()
    }

    fun unlock() {
        _unlocked.value = true
        recordUserInteraction()
    }

    fun lock() {
        _unlocked.value = false
        container.vaultAuth.lock() // clear session key — crypto boundary
    }

    fun onAppBackgrounded() {
        val s = settings.value
        if (s?.autoLockEnabled == true && _unlocked.value) {
            lock()
        }
    }
}
