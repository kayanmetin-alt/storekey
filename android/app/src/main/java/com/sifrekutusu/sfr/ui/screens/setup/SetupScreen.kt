package com.sifrekutusu.sfr.ui.screens.setup

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.sifrekutusu.sfr.ui.LocalAppContainer
import com.sifrekutusu.sfr.ui.components.PasswordField
import com.sifrekutusu.sfr.util.PasswordValidator
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SetupScreen(
    onSetupCompleted: () -> Unit,
) {
    val container = LocalAppContainer.current
    val scope = rememberCoroutineScope()

    var password by remember { mutableStateOf("") }
    var confirm by remember { mutableStateOf("") }
    var question by remember { mutableStateOf("") }
    var answer by remember { mutableStateOf("") }
    var error by remember { mutableStateOf("") }
    var loading by remember { mutableStateOf(false) }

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
                container.secureStore.saveUserPassword(password)
                // Single atomic DataStore edit: recovery + lock + installed=true
                container.settingsRepository.completeSetup(
                    recoveryQuestion = question.trim(),
                    recoveryAnswer = answer,
                    securityLockEnabled = true,
                )
                loading = false
                onSetupCompleted()
            } catch (t: Throwable) {
                loading = false
                error = "Parola kaydedilemedi. Lütfen tekrar deneyin."
            }
        }
    }

    Scaffold(
        topBar = { TopAppBar(title = { Text("Kurulum") }) }
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text("Kasanızı Oluşturun")
            Text("Güçlü bir ana parola belirleyin.")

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
                modifier = Modifier.fillMaxWidth()
            )
            OutlinedTextField(
                value = answer,
                onValueChange = { answer = it },
                label = { Text("Cevabı") },
                singleLine = true,
                modifier = Modifier.fillMaxWidth()
            )

            if (error.isNotBlank()) {
                Text(error, color = MaterialTheme.colorScheme.error)
            }

            Button(
                onClick = { submit() },
                enabled = !loading,
                modifier = Modifier.fillMaxWidth()
            ) {
                Text("Kasanı Oluştur")
            }

            if (loading) {
                CircularProgressIndicator()
            }
        }
    }
}

