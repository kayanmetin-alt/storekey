package com.sifrekutusu.sfr.ui.screens.login

import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Fingerprint
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import com.sifrekutusu.sfr.data.settings.SettingsState
import com.sifrekutusu.sfr.ui.LocalAppContainer
import com.sifrekutusu.sfr.ui.components.PasswordField
import com.sifrekutusu.sfr.util.AppConstants
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

@Composable
fun LoginScreen(
    onUnlock: () -> Unit,
    onGoRecovery: () -> Unit,
) {
    val container = LocalAppContainer.current
    val context = LocalContext.current
    val activity = context as FragmentActivity
    val scope = rememberCoroutineScope()

    var password by remember { mutableStateOf("") }
    var error by remember { mutableStateOf("") }

    var nowSec by remember { mutableLongStateOf(System.currentTimeMillis() / 1000) }
    var settings by remember { mutableStateOf(SettingsState()) }

    var biometricTried by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        container.settingsRepository.settingsFlow.collect { s ->
            settings = s
        }
    }

    LaunchedEffect(Unit) {
        while (true) {
            nowSec = System.currentTimeMillis() / 1000
            container.settingsRepository.normalizeLockoutIfExpired(nowSec)
            delay(1_000)
        }
    }

    val locked = settings.securityLockEnabled && nowSec < settings.lockoutEndEpochSec
    val remaining = if (locked) (settings.lockoutEndEpochSec - nowSec).toInt().coerceAtLeast(0) else 0

    fun unlock() {
        scope.launch { container.settingsRepository.resetLockoutCounters() }
        onUnlock()
    }

    fun tryBiometric() {
        if (locked) return
        if (!settings.useBiometric) return

        val authenticators =
            BiometricManager.Authenticators.BIOMETRIC_STRONG or BiometricManager.Authenticators.BIOMETRIC_WEAK
        val can = BiometricManager.from(context).canAuthenticate(authenticators)
        if (can != BiometricManager.BIOMETRIC_SUCCESS) return

        val executor = ContextCompat.getMainExecutor(context)
        val prompt = BiometricPrompt(activity, executor, object : BiometricPrompt.AuthenticationCallback() {
            override fun onAuthenticationSucceeded(result: BiometricPrompt.AuthenticationResult) {
                scope.launch {
                    if (container.vaultAuth.unlockWithCachedKey()) {
                        unlock()
                    }
                }
            }
        })

        val promptInfo = BiometricPrompt.PromptInfo.Builder()
            .setTitle("Biyometrik doğrulama")
            .setSubtitle("Kasanızı açmak için doğrulama gerekiyor")
            .setNegativeButtonText("İptal")
            .setAllowedAuthenticators(authenticators)
            .build()

        prompt.authenticate(promptInfo)
    }

    LaunchedEffect(settings.useBiometric, locked) {
        if (!biometricTried && settings.useBiometric && !locked) {
            biometricTried = true
            tryBiometric()
        }
    }

    fun login() {
        if (locked) return
        if (password.isBlank()) {
            error = "Parola boş olamaz"
            return
        }
        scope.launch {
            val ok = container.vaultAuth.unlockWithPassword(password)
            if (ok) {
                unlock()
            } else {
                error = "Yanlış parola"
                if (settings.securityLockEnabled) {
                    container.settingsRepository.incrementFailedAttempts(
                        nowEpochSec = nowSec,
                        maxAttempts = AppConstants.MAX_FAILED_ATTEMPTS,
                        lockoutDurationSec = AppConstants.LOCKOUT_DURATION_SEC
                    )
                }
                delay(500)
                password = ""
                error = ""
            }
        }
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black)
            .padding(24.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp, alignment = Alignment.CenterVertically),
        horizontalAlignment = Alignment.CenterHorizontally
    ) {
        Text(
            text = if (locked) "Sistem Kilitlendi" else "Kasa Kilitli",
            color = Color.White,
            style = MaterialTheme.typography.headlineSmall
        )

        Spacer(Modifier.height(8.dp))

        androidx.compose.material3.Icon(
            imageVector = if (settings.useBiometric) Icons.Filled.Fingerprint else Icons.Filled.Lock,
            contentDescription = null,
            tint = if (locked) Color.Red else Color(0xFF4C8DFF),
            modifier = Modifier.height(72.dp)
        )

        if (locked) {
            Text("Çok fazla hatalı deneme.", color = Color.Gray)
            Text("$remaining saniye bekleyin", color = Color.White)
        } else {
            PasswordField(
                label = "Parola",
                value = password,
                onValueChange = { password = it },
            )

            if (error.isNotBlank()) {
                Text(error, color = MaterialTheme.colorScheme.error)
            }

            Button(
                onClick = { login() },
                modifier = Modifier.fillMaxWidth()
            ) { Text("Giriş Yap") }

            Button(
                onClick = { onGoRecovery() },
                modifier = Modifier.fillMaxWidth()
            ) { Text("Parolamı Unuttum") }

            if (settings.useBiometric) {
                Button(
                    onClick = { tryBiometric() },
                    modifier = Modifier.fillMaxWidth()
                ) { Text("Biyometrik ile Aç") }
            }
        }
    }
}

