package com.sifrekutusu.sfr.ui.screens.recovery

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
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
import androidx.compose.ui.unit.dp
import com.sifrekutusu.sfr.data.settings.SettingsState
import com.sifrekutusu.sfr.ui.LocalAppContainer
import com.sifrekutusu.sfr.ui.components.PasswordField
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

    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black)
            .padding(24.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
    ) {
        Text("Parola Sıfırlama", color = Color.White, style = MaterialTheme.typography.headlineSmall)

        if (locked) {
            Spacer(Modifier.height(12.dp))
            Text("Güvenlik Kilidi", color = Color.Red)
            Text("$remaining", color = Color.Red, style = MaterialTheme.typography.displaySmall)
            Text("saniye sonra tekrar deneyin", color = Color.Gray)
            Spacer(Modifier.height(12.dp))
            Button(onClick = onDone, modifier = Modifier.fillMaxWidth()) { Text("Geri Dön") }
            return@Column
        }

        if (success) {
            Text("Başarılı", color = Color.Green)
            Button(onClick = onDone, modifier = Modifier.fillMaxWidth()) { Text("Geri Dön") }
            return@Column
        }

        if (step == 1) {
            Text(settings.recoveryQuestion.ifBlank { "Güvenlik sorusu yok." }, color = Color.White)
            OutlinedTextField(
                value = answer,
                onValueChange = { answer = it },
                label = { Text("Cevabınız") },
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )
            if (message.isNotBlank()) Text(message, color = Color.Yellow)
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Button(onClick = onDone, modifier = Modifier.weight(1f)) { Text("İptal") }
                Button(onClick = { checkAnswer() }, modifier = Modifier.weight(1f)) { Text("Devam Et") }
            }
        } else {
            PasswordField(label = "Yeni Parola", value = newPass, onValueChange = { newPass = it })
            PasswordField(label = "Tekrar", value = newPass2, onValueChange = { newPass2 = it })
            if (message.isNotBlank()) Text(message, color = MaterialTheme.colorScheme.error)
            Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                Button(onClick = onDone, modifier = Modifier.weight(1f)) { Text("İptal") }
                Button(onClick = { resetPassword() }, modifier = Modifier.weight(1f), enabled = !loading) { Text("Kaydet") }
            }
        }
    }
}

