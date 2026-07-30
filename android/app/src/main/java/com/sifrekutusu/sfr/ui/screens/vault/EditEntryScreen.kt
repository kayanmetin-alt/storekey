package com.sifrekutusu.sfr.ui.screens.vault

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import com.sifrekutusu.sfr.data.db.PasswordRecord
import com.sifrekutusu.sfr.ui.LocalAppContainer
import com.sifrekutusu.sfr.ui.components.PasswordField
import com.sifrekutusu.sfr.ui.theme.Ink
import com.sifrekutusu.sfr.ui.theme.OnSlate
import com.sifrekutusu.sfr.ui.theme.TealInk
import com.sifrekutusu.sfr.ui.theme.VaultAtmosphere
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun EditEntryScreen(
    recordId: String,
    onDone: () -> Unit,
) {
    val container = LocalAppContainer.current
    val scope = rememberCoroutineScope()

    var record by remember { mutableStateOf<PasswordRecord?>(null) }
    var loading by remember { mutableStateOf(true) }
    var saving by remember { mutableStateOf(false) }
    var error by remember { mutableStateOf("") }

    var siteName by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var currentPlain by remember { mutableStateOf<String?>(null) }

    var keepOld by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        container.settingsRepository.settingsFlow.collect { s ->
            keepOld = s.keepOldPasswords
        }
    }

    LaunchedEffect(recordId) {
        loading = true
        val r = container.vaultRepository.getById(recordId)
        record = r
        if (r != null) {
            siteName = r.siteName
            currentPlain = container.vaultRepository.decrypt(r.encryptedData)
        }
        loading = false
    }

    LaunchedEffect(keepOld, record) {
        // iOS davranışı:
        // - eski şifreleri sakla açıkken: mevcut şifre gösterilir, yeni şifre alanı boş başlar
        // - kapalıyken: şifre alanı mevcut şifre ile dolu başlar
        val plain = currentPlain.orEmpty()
        password = if (keepOld) "" else plain
    }

    fun save() {
        val r = record ?: return
        if (siteName.isBlank()) {
            error = "Site adı boş olamaz"
            return
        }
        // keepOld açıkken boş yeni şifre = yalnızca yeniden adlandır (iOS davranışı)
        if (!keepOld && password.isBlank()) {
            error = "Site adı ve şifre boş olamaz"
            return
        }
        error = ""
        saving = true
        scope.launch {
            try {
                container.vaultRepository.updateRecord(
                    record = r,
                    newSiteName = siteName.trim(),
                    newPlainPassword = password,
                    keepOld = keepOld,
                )
                saving = false
                onDone()
            } catch (_: Throwable) {
                saving = false
                error = "Kayıt güncellenemedi. Lütfen tekrar deneyin."
            }
        }
    }

    VaultAtmosphere {
        Scaffold(
            containerColor = Color.Transparent,
            topBar = {
                TopAppBar(
                    title = { Text("Kaydı Düzenle", color = Ink) },
                    colors = TopAppBarDefaults.topAppBarColors(containerColor = Color.Transparent),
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
                if (loading) {
                    CircularProgressIndicator(color = TealInk)
                    return@Column
                }
                if (record == null) {
                    Text("Kayıt bulunamadı")
                    Button(
                        onClick = onDone,
                        colors = ButtonDefaults.buttonColors(containerColor = TealInk, contentColor = OnSlate)
                    ) { Text("Geri") }
                    return@Column
                }

                OutlinedTextField(
                    value = siteName,
                    onValueChange = { siteName = it },
                    label = { Text("Site Adı") },
                    singleLine = true,
                    modifier = Modifier.fillMaxWidth(),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedBorderColor = TealInk,
                        cursorColor = TealInk,
                        focusedLabelColor = TealInk,
                    )
                )

                if (keepOld) {
                    Text("Mevcut Şifre", style = MaterialTheme.typography.labelMedium)
                    Text(currentPlain ?: "Hata", color = MaterialTheme.colorScheme.onSurfaceVariant)
                    PasswordField(
                        label = "Yeni Şifre Girin",
                        value = password,
                        onValueChange = { password = it },
                    )
                } else {
                    PasswordField(
                        label = "Şifre",
                        value = password,
                        onValueChange = { password = it },
                    )
                }

                if (error.isNotBlank()) Text(error, color = MaterialTheme.colorScheme.error)

                val updateEnabled = !saving && siteName.isNotBlank() && (keepOld || password.isNotBlank())
                Button(
                    onClick = { save() },
                    enabled = updateEnabled,
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(containerColor = TealInk, contentColor = OnSlate)
                ) {
                    Text("GÜNCELLE")
                }

                val history = record?.pastEncrypted.orEmpty()
                if (history.isNotEmpty()) {
                    Text("Şifre Geçmişi", style = MaterialTheme.typography.titleMedium)
                    history.forEach { enc ->
                        val plain = container.vaultRepository.decrypt(enc)
                        Text(plain ?: "Hata", color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                }
            }
        }
    }
}

