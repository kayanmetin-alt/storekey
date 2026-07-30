package com.sifrekutusu.sfr.ui.screens.login

import androidx.biometric.BiometricManager
import androidx.biometric.BiometricPrompt
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Fingerprint
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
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
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.scale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import androidx.fragment.app.FragmentActivity
import com.sifrekutusu.sfr.R
import com.sifrekutusu.sfr.data.settings.SettingsState
import com.sifrekutusu.sfr.ui.LocalAppContainer
import com.sifrekutusu.sfr.ui.components.PasswordField
import com.sifrekutusu.sfr.ui.theme.Danger
import com.sifrekutusu.sfr.ui.theme.LockAtmosphere
import com.sifrekutusu.sfr.ui.theme.OnSlate
import com.sifrekutusu.sfr.ui.theme.OnSlateMuted
import com.sifrekutusu.sfr.ui.theme.TealInk
import com.sifrekutusu.sfr.ui.theme.TealInkSoft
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
    val brand = stringResource(R.string.app_name)

    var password by remember { mutableStateOf("") }
    var error by remember { mutableStateOf("") }

    var nowSec by remember { mutableLongStateOf(System.currentTimeMillis() / 1000) }
    var settings by remember { mutableStateOf(SettingsState()) }

    var biometricTried by remember { mutableStateOf(false) }
    var appeared by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        appeared = true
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

    val alpha by animateFloatAsState(if (appeared) 1f else 0f, tween(500), label = "fade")
    val scale by animateFloatAsState(if (appeared) 1f else 0.94f, tween(520), label = "scale")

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

    LockAtmosphere {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 28.dp)
                .alpha(alpha),
            verticalArrangement = Arrangement.spacedBy(14.dp, alignment = Alignment.CenterVertically),
            horizontalAlignment = Alignment.CenterHorizontally
        ) {
            Icon(
                imageVector = if (settings.useBiometric) Icons.Filled.Fingerprint else Icons.Filled.Lock,
                contentDescription = null,
                tint = if (locked) Danger else TealInkSoft,
                modifier = Modifier
                    .size(64.dp)
                    .scale(scale)
            )

            Text(
                text = brand,
                color = OnSlate,
                style = MaterialTheme.typography.displayMedium,
            )

            Text(
                text = if (locked) "Sistem Kilitlendi" else "Kasa Kilitli",
                color = if (locked) Danger else OnSlate,
                style = MaterialTheme.typography.headlineMedium
            )

            if (locked) {
                Text("Çok fazla hatalı deneme.", color = OnSlateMuted)
                Text("$remaining saniye bekleyin", color = OnSlate, style = MaterialTheme.typography.titleMedium)
            } else {
                Text(
                    text = "Ana parolanızla veya biyometrikle açın.",
                    color = OnSlateMuted,
                    style = MaterialTheme.typography.bodyMedium
                )

                Spacer(Modifier.height(4.dp))

                PasswordField(
                    label = "Parola",
                    value = password,
                    onValueChange = { password = it },
                    onDarkSurface = true,
                )

                if (error.isNotBlank()) {
                    Text(error, color = Danger, style = MaterialTheme.typography.labelMedium)
                }

                Button(
                    onClick = { login() },
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = TealInk,
                        contentColor = OnSlate,
                    )
                ) { Text("Giriş Yap") }

                if (settings.useBiometric) {
                    TextButton(onClick = { tryBiometric() }) {
                        Text("Biyometrik ile Aç", color = TealInkSoft)
                    }
                }

                TextButton(onClick = { onGoRecovery() }) {
                    Text("Parolamı Unuttum", color = OnSlateMuted)
                }
            }
        }
    }
}
