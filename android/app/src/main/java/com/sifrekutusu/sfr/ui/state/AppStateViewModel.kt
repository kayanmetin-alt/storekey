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

    private val _hasMasterPassword = MutableStateFlow(container.secureStore.hasUserPassword())
    val hasMasterPassword: StateFlow<Boolean> = _hasMasterPassword.asStateFlow()

    private val _lastInteractionMs = MutableStateFlow(System.currentTimeMillis())

    init {
        // Wipe only on first load when !installed (leftover clean-slate), or on
        // installed true→false (account delete). Mid-setup prefs edits while
        // still !installed must not wipe (SetupScreen uses atomic completeSetup).
        viewModelScope.launch {
            var previousInstalled: Boolean? = null
            container.settingsRepository.settingsFlow.collect { s ->
                val prev = previousInstalled
                previousInstalled = s.installed

                val shouldWipe = when (prev) {
                    null -> !s.installed // first confirmed emission: clean slate for setup
                    true -> !s.installed // true → false: account deleted
                    false -> false // still not installed (mid-setup edits): do not wipe
                }
                if (shouldWipe) {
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
        val s = settings.value
        if (s?.autoLockEnabled == true && _unlocked.value) {
            lock()
        }
    }
}
