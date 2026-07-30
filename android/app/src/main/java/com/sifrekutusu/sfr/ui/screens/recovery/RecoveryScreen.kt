package com.sifrekutusu.sfr.ui.screens.recovery

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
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
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import com.sifrekutusu.sfr.data.settings.SettingsState
import com.sifrekutusu.sfr.ui.LocalAppContainer
import com.sifrekutusu.sfr.ui.components.PasswordField
import com.sifrekutusu.sfr.ui.theme.Danger
import com.sifrekutusu.sfr.ui.theme.Ink
import com.sifrekutusu.sfr.ui.theme.InkMuted
import com.sifrekutusu.sfr.ui.theme.LockAtmosphere
import com.sifrekutusu.sfr.ui.theme.OnSlate
import com.sifrekutusu.sfr.ui.theme.OnSlateMuted
import com.sifrekutusu.sfr.ui.theme.Success
import com.sifrekutusu.sfr.ui.theme.SurfaceElevated
import com.sifrekutusu.sfr.ui.theme.TealInk
import com.sifrekutusu.sfr.util.AppConstants
import com.sifrekutusu.sfr.util.PasswordValidator
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

@Composable
fun RecoveryScreen(
    onDone: () -> Unit,
) {
    val container = LocalAppContainer.current
    val scope = rememberCoroutineScope()

    var settings by remember { mutableStateOf(SettingsState()) }
    var nowSec by remember { mutableLongStateOf(System.currentTimeMillis() / 1000) }

    var step by remember { mutableStateOf(1) }
    var success by remember { mutableStateOf(false) }
    var message by remember { mutableStateOf("") }
    var loading by remember { mutableStateOf(false) }

    var answer by remember { mutableStateOf("") }
    var newPass by remember { mutableStateOf("") }
    var newPass2 by remember { mutableStateOf("") }

    LaunchedEffect(Unit) {
        container.settingsRepository.settingsFlow.collect { s -> settings = s }
    }
    LaunchedEffect(Unit) {
        while (true) {
            nowSec = System.currentTimeMillis() / 1000
            container.settingsRepository.normalizeRecoveryLockoutIfExpired(nowSec)
            delay(1_000)
        }
    }

    val locked = nowSec < settings.recoveryLockoutEndEpochSec
    val remaining = if (locked) (settings.recoveryLockoutEndEpochSec - nowSec).toInt().coerceAtLeast(0) else 0

    fun checkAnswer() {
        scope.launch {
            val ok = container.vaultAuth.verifyRecoveryAnswerSuspend(answer)
            if (ok) {
                message = ""
                step = 2
                container.settingsRepository.resetRecoveryLockoutCounters()
            } else {
                container.settingsRepository.incrementRecoveryAttempts(
                    nowEpochSec = nowSec,
                    baseDurationSec = AppConstants.RECOVERY_LOCKOUT_BASE_SEC
                )
                message = "Yanlış cevap! (${settings.recoveryFailedAttempts + 1} Hata)"
            }
        }
    }

    fun resetPassword() {
        message = ""
        val validation = PasswordValidator.validateSetup(newPass, newPass2)
        if (!validation.isValid) {
            message = validation.errorMessage ?: "Geçersiz parola"
            return
        }
        loading = true
        scope.launch {
            val ok = container.vaultAuth.resetPasswordWithRecovery(answer, newPass)
            if (ok) {
                container.settingsRepository.resetRecoveryLockoutCounters()
                loading = false
                success = true
            } else {
                loading = false
                message = "Parola sıfırlanamadı. Lütfen tekrar deneyin."
            }
        }
    }

    val fieldColors = OutlinedTextFieldDefaults.colors(
        focusedTextColor = Ink,
        unfocusedTextColor = Ink,
        focusedContainerColor = SurfaceElevated,
        unfocusedContainerColor = SurfaceElevated,
        focusedBorderColor = TealInk,
        unfocusedBorderColor = Color.Transparent,
        focusedLabelColor = TealInk,
        unfocusedLabelColor = InkMuted,
        cursorColor = TealInk,
    )

    LockAtmosphere {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(24.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Text(
                "Parola Sıfırlama",
                color = OnSlate,
                style = MaterialTheme.typography.headlineMedium
            )

            if (locked) {
                Spacer(Modifier.height(12.dp))
                Text("Güvenlik Kilidi", color = Danger)
                Text(
                    "$remaining",
                    color = Danger,
                    style = MaterialTheme.typography.displayMedium
                )
                Text("saniye sonra tekrar deneyin", color = OnSlateMuted)
                Spacer(Modifier.height(12.dp))
                Button(
                    onClick = onDone,
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(containerColor = TealInk, contentColor = OnSlate)
                ) { Text("Geri Dön") }
                return@Column
            }

            if (success) {
                Text("Parolanız güncellendi.", color = Success)
                Button(
                    onClick = onDone,
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(containerColor = TealInk, contentColor = OnSlate)
                ) { Text("Geri Dön") }
                return@Column
            }

            if (step == 1) {
                Text(
                    settings.recoveryQuestion.ifBlank { "Güvenlik sorusu yok." },
                    color = OnSlate,
                    style = MaterialTheme.typography.bodyLarge
                )
                OutlinedTextField(
                    value = answer,
                    onValueChange = { answer = it },
                    label = { Text("Cevabınız") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth(),
                    colors = fieldColors,
                )
                if (message.isNotBlank()) Text(message, color = Danger)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    TextButton(onClick = onDone, modifier = Modifier.weight(1f)) {
                        Text("İptal", color = Danger)
                    }
                    Button(
                        onClick = { checkAnswer() },
                        modifier = Modifier.weight(1f),
                        colors = ButtonDefaults.buttonColors(containerColor = TealInk, contentColor = OnSlate)
                    ) { Text("Devam Et") }
                }
            } else {
                PasswordField(
                    label = "Yeni Parola",
                    value = newPass,
                    onValueChange = { newPass = it },
                    onDarkSurface = true,
                )
                PasswordField(
                    label = "Tekrar",
                    value = newPass2,
                    onValueChange = { newPass2 = it },
                    onDarkSurface = true,
                )
                if (message.isNotBlank()) Text(message, color = Danger)
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(12.dp)
                ) {
                    TextButton(onClick = onDone, modifier = Modifier.weight(1f)) {
                        Text("İptal", color = Danger)
                    }
                    Button(
                        onClick = { resetPassword() },
                        modifier = Modifier.weight(1f),
                        enabled = !loading,
                        colors = ButtonDefaults.buttonColors(containerColor = TealInk, contentColor = OnSlate)
                    ) { Text("Kaydet") }
                }
            }
        }
    }
}
