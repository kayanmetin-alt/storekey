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
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import com.sifrekutusu.sfr.ui.LocalAppContainer
import com.sifrekutusu.sfr.ui.components.PasswordField
import com.sifrekutusu.sfr.ui.theme.Ink
import com.sifrekutusu.sfr.ui.theme.OnSlate
import com.sifrekutusu.sfr.ui.theme.TealInk
import com.sifrekutusu.sfr.ui.theme.VaultAtmosphere
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun AddEntryScreen(
    onDone: () -> Unit,
) {
    val container = LocalAppContainer.current
    val scope = rememberCoroutineScope()

    var siteName by remember { mutableStateOf("") }
    var password by remember { mutableStateOf("") }
    var error by remember { mutableStateOf("") }
    var loading by remember { mutableStateOf(false) }

    fun save() {
        if (siteName.isBlank() || password.isBlank()) {
            error = "Site adı ve şifre boş olamaz"
            return
        }
        error = ""
        loading = true
        scope.launch {
            try {
                container.vaultRepository.addRecord(siteName.trim(), password)
                loading = false
                onDone()
            } catch (_: Throwable) {
                loading = false
                error = "Kayıt eklenemedi. Lütfen tekrar deneyin."
            }
        }
    }

    VaultAtmosphere {
        Scaffold(
            containerColor = Color.Transparent,
            topBar = {
                TopAppBar(
                    title = { Text("Yeni Kayıt", color = Ink) },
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

                PasswordField(
                    label = "Şifre",
                    value = password,
                    onValueChange = { password = it },
                )

                if (error.isNotBlank()) Text(error, color = androidx.compose.material3.MaterialTheme.colorScheme.error)

                Button(
                    onClick = { save() },
                    enabled = !loading && siteName.isNotBlank() && password.isNotBlank(),
                    modifier = Modifier.fillMaxWidth(),
                    colors = ButtonDefaults.buttonColors(containerColor = TealInk, contentColor = OnSlate)
                ) {
                    Text("KAYDET")
                }

                if (loading) CircularProgressIndicator(color = TealInk)
            }
        }
    }
}

