package com.sifrekutusu.sfr.ui.screens.settings

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.sifrekutusu.sfr.data.settings.SettingsState
import com.sifrekutusu.sfr.ui.LocalAppContainer
import com.sifrekutusu.sfr.ui.components.PasswordField
import com.sifrekutusu.sfr.util.PasswordValidator
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsScreen(
    onDone: () -> Unit,
    onAccountDeleted: () -> Unit,
    onOpenRecycleBin: () -> Unit,
) {
    val container = LocalAppContainer.current
    val scope = rememberCoroutineScope()

    var settings by remember { mutableStateOf(SettingsState()) }
    var loading by remember { mutableStateOf(false) }

    var changePassOpen by remember { mutableStateOf(false) }
    var deleteOpen by remember { mutableStateOf(false) }

    var oldPass by remember { mutableStateOf("") }
    var newPass by remember { mutableStateOf("") }
    var newPass2 by remember { mutableStateOf("") }
    var deletePass by remember { mutableStateOf("") }
    var message by remember { mutableStateOf("") }

    LaunchedEffect(Unit) {
        container.settingsRepository.settingsFlow.collect { s -> settings = s }
    }

    fun changePassword() {
        message = ""
        loading = true
        scope.launch {
            val real = container.secureStore.getUserPasswordOrNull()
            if (real == null || oldPass != real) {
                loading = false
                message = "Mevcut parola yanlış"
                return@launch
            }
            val validation = PasswordValidator.validateSetup(newPass, newPass2)
            if (!validation.isValid) {
                loading = false
                message = validation.errorMessage ?: "Geçersiz parola"
                return@launch
            }
            container.secureStore.saveUserPassword(newPass)
            loading = false
            onDone()
        }
    }

    fun deleteAccount() {
        message = ""
        loading = true
        scope.launch {
            val real = container.secureStore.getUserPasswordOrNull()
            if (real == null || deletePass != real) {
                loading = false
                message = "Parola yanlış"
                return@launch
            }
            try {
                container.vaultRepository.deleteAll()
                container.secureStore.reset()
                container.cryptoManager.reset()
                container.settingsRepository.clearAll()
                loading = false
                onAccountDeleted()
            } catch (_: Throwable) {
                loading = false
                message = "Veriler silinemedi. Lütfen tekrar deneyin."
            }
        }
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Ayarlar") },
                actions = {
                    Button(onClick = onDone) { Text("Bitti") }
                }
            )
        }
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            SettingRow(
                title = "Eski Şifreleri Sakla",
                checked = settings.keepOldPasswords,
                onCheckedChange = { v -> scope.launch { container.settingsRepository.setKeepOldPasswords(v) } }
            )
            SettingRow(
                title = "Listede Şifreleri Maskele",
                checked = settings.maskInList,
                onCheckedChange = { v -> scope.launch { container.settingsRepository.setMaskInList(v) } }
            )
            SettingRow(
                title = "Biyometrik ile Giriş",
                checked = settings.useBiometric,
                onCheckedChange = { v -> scope.launch { container.settingsRepository.setUseBiometric(v) } }
            )
            SettingRow(
                title = "Güvenlik Kilidi (5 Yanlışta Kitle)",
                checked = settings.securityLockEnabled,
                onCheckedChange = { v -> scope.launch { container.settingsRepository.setSecurityLockEnabled(v) } }
            )
            SettingRow(
                title = "Otomatik Kilitleme (1 Dk)",
                checked = settings.autoLockEnabled,
                onCheckedChange = { v -> scope.launch { container.settingsRepository.setAutoLockEnabled(v) } }
            )

            Button(
                onClick = onOpenRecycleBin,
                modifier = Modifier.fillMaxWidth()
            ) {
                Text("Silinen Şifreler (30 gün)")
            }

            SettingRow(
                title = "Ana Parolamı Değiştir",
                checked = changePassOpen,
                onCheckedChange = { changePassOpen = it }
            )

            if (changePassOpen) {
                PasswordField(label = "Mevcut Parola", value = oldPass, onValueChange = { oldPass = it })
                PasswordField(label = "Yeni Parola", value = newPass, onValueChange = { newPass = it })
                PasswordField(label = "Tekrar", value = newPass2, onValueChange = { newPass2 = it })
                Button(onClick = { changePassword() }, enabled = !loading, modifier = Modifier.fillMaxWidth()) {
                    Text("Parolayı Güncelle")
                }
            }

            SettingRow(
                title = "Hesabımı ve Verileri Sil",
                checked = deleteOpen,
                onCheckedChange = { deleteOpen = it }
            )

            if (deleteOpen) {
                Text("Bu işlem geri alınamaz. Tüm şifreleriniz kalıcı olarak silinecektir.", color = MaterialTheme.colorScheme.error)
                PasswordField(label = "Onay için parolanızı girin", value = deletePass, onValueChange = { deletePass = it })
                Button(onClick = { deleteAccount() }, enabled = !loading, modifier = Modifier.fillMaxWidth()) {
                    Text("HESABIMI SİL")
                }
            }

            if (message.isNotBlank()) {
                Text(message, color = MaterialTheme.colorScheme.error)
            }
            if (loading) CircularProgressIndicator()
        }
    }
}

@Composable
private fun SettingRow(
    title: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit,
) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        horizontalArrangement = Arrangement.SpaceBetween
    ) {
        Text(title)
        Switch(checked = checked, onCheckedChange = onCheckedChange)
    }
}

