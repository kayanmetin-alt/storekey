package com.sifrekutusu.sfr.ui.screens.setup

import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.tween
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.sifrekutusu.sfr.R
import com.sifrekutusu.sfr.ui.LocalAppContainer
import com.sifrekutusu.sfr.ui.components.PasswordField
import com.sifrekutusu.sfr.ui.theme.Ink
import com.sifrekutusu.sfr.ui.theme.InkMuted
import com.sifrekutusu.sfr.ui.theme.OnSlate
import com.sifrekutusu.sfr.ui.theme.TealInk
import com.sifrekutusu.sfr.ui.theme.VaultAtmosphere
import com.sifrekutusu.sfr.util.PasswordValidator
import kotlinx.coroutines.launch

@Composable
fun SetupScreen(
    onSetupCompleted: () -> Unit,
) {
    val container = LocalAppContainer.current
    val scope = rememberCoroutineScope()
    val brand = stringResource(R.string.app_name)

    var password by remember { mutableStateOf("") }
    var confirm by remember { mutableStateOf("") }
    var question by remember { mutableStateOf("") }
    var answer by remember { mutableStateOf("") }
    var error by remember { mutableStateOf("") }
    var loading by remember { mutableStateOf(false) }
    var appeared by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) { appeared = true }
    val alpha by animateFloatAsState(if (appeared) 1f else 0f, tween(480), label = "setupFade")

    fun submit() {
        error = ""
        val validation = PasswordValidator.validateSetup(password, confirm)
        if (!validation.isValid) {
            error = validation.errorMessage ?: "Geçersiz parola"
            return
        }
        if (question.isBlank() || answer.isBlank()) {
            error = "Güvenlik sorusu gerekli."
            return
        }

        loading = true
        scope.launch {
            try {
                container.vaultAuth.createVault(password, answer)
                container.settingsRepository.completeSetup(
                    recoveryQuestion = question.trim(),
                    securityLockEnabled = true,
                )
                loading = false
                onSetupCompleted()
            } catch (_: Throwable) {
                loading = false
                error = "Parola kaydedilemedi. Lütfen tekrar deneyin."
            }
        }
    }

    val fieldColors = OutlinedTextFieldDefaults.colors(
        focusedBorderColor = TealInk,
        cursorColor = TealInk,
        focusedLabelColor = TealInk,
    )

    VaultAtmosphere {
        Column(
            modifier = Modifier
                .fillMaxSize()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp, vertical = 28.dp)
                .alpha(alpha),
            verticalArrangement = Arrangement.spacedBy(12.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
        ) {
            Icon(
                imageVector = Icons.Filled.Lock,
                contentDescription = null,
                tint = TealInk,
                modifier = Modifier.height(48.dp)
            )
            Text(
                text = brand,
                style = MaterialTheme.typography.displayMedium,
                color = Ink,
                textAlign = TextAlign.Center,
            )
            Text(
                text = "Kasanızı Oluşturun",
                style = MaterialTheme.typography.headlineMedium,
                color = Ink,
            )
            Text(
                text = "Güçlü bir ana parola belirleyin.",
                style = MaterialTheme.typography.bodyMedium,
                color = InkMuted,
                textAlign = TextAlign.Center,
            )

            Spacer(Modifier.height(8.dp))

            PasswordField(
                label = "Parola",
                value = password,
                onValueChange = { password = it },
            )
            PasswordField(
                label = "Tekrar",
                value = confirm,
                onValueChange = { confirm = it },
            )

            OutlinedTextField(
                value = question,
                onValueChange = { question = it },
                label = { Text("Güvenlik Sorusu") },
                singleLine = true,
                modifier = Modifier.fillMaxWidth(),
                colors = fieldColors,
            )
            OutlinedTextField(
                value = answer,
                onValueChange = { answer = it },
                label = { Text("Cevabı") },
                singleLine = true,
                modifier = Modifier.fillMaxWidth(),
                colors = fieldColors,
            )

            if (error.isNotBlank()) {
                Text(error, color = MaterialTheme.colorScheme.error)
            }

            Button(
                onClick = { submit() },
                enabled = !loading,
                modifier = Modifier.fillMaxWidth(),
                colors = ButtonDefaults.buttonColors(
                    containerColor = TealInk,
                    contentColor = OnSlate,
                )
            ) {
                Text("Kasanı Oluştur")
            }

            if (loading) {
                CircularProgressIndicator(color = TealInk)
            }
        }
    }
}
