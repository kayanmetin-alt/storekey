package com.sifrekutusu.sfr.ui.screens.vault

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.itemsIndexed
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.ArrowDownward
import androidx.compose.material.icons.filled.ArrowUpward
import androidx.compose.material.icons.filled.ContentCopy
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Lock
import androidx.compose.material.icons.filled.RemoveRedEye
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Reorder
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.sifrekutusu.sfr.data.db.PasswordRecord
import com.sifrekutusu.sfr.ui.LocalAppContainer
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun VaultListScreen(
    onLock: () -> Unit,
    onOpenSettings: () -> Unit,
    onOpenAdd: () -> Unit,
    onOpenEdit: (String) -> Unit,
) {
    val container = LocalAppContainer.current
    val vm: VaultViewModel = viewModel(factory = VaultViewModelFactory(container))
    val scope = rememberCoroutineScope()
    val snackbarHostState = remember { SnackbarHostState() }

    val settings by vm.settings.collectAsStateWithLifecycle()
    val records by vm.filtered.collectAsStateWithLifecycle()
    val search by vm.search.collectAsStateWithLifecycle()
    val expandedId by vm.expandedId.collectAsStateWithLifecycle()
    val reorderMode by vm.reorderMode.collectAsStateWithLifecycle()

    var pendingDelete by remember { mutableStateOf<PasswordRecord?>(null) }

    pendingDelete?.let { record ->
        AlertDialog(
            onDismissRequest = { pendingDelete = null },
            title = { Text("Kaydı Sil") },
            text = {
                Text(
                    "\"${record.siteName}\" kaydı silinenlere gönderilecektir. 30 gün içinde geri yüklenebilir."
                )
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        vm.delete(record)
                        pendingDelete = null
                    }
                ) { Text("Sil") }
            },
            dismissButton = {
                TextButton(onClick = { pendingDelete = null }) { Text("İptal") }
            },
        )
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Şifrelerim") },
                navigationIcon = {
                    IconButton(onClick = onOpenSettings) {
                        Icon(Icons.Filled.Settings, contentDescription = null)
                    }
                },
                actions = {
                    IconButton(onClick = onLock) {
                        Icon(Icons.Filled.Lock, contentDescription = null)
                    }
                    if (search.isBlank()) {
                        IconButton(onClick = { vm.toggleReorderMode() }) {
                            Icon(Icons.Filled.Reorder, contentDescription = null)
                        }
                    }
                    IconButton(onClick = onOpenAdd) {
                        Icon(Icons.Filled.Add, contentDescription = null)
                    }
                }
            )
        },
        snackbarHost = { SnackbarHost(snackbarHostState) }
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .padding(12.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            androidx.compose.material3.OutlinedTextField(
                value = search,
                onValueChange = { vm.setSearch(it) },
                label = { Text("Kayıtlarda Ara") },
                modifier = Modifier.fillMaxWidth(),
                singleLine = true
            )

            if (records.isEmpty()) {
                Text(
                    text = if (search.isBlank()) "Kasa Boş" else "Bulunamadı",
                    style = MaterialTheme.typography.bodyLarge
                )
            } else {
                LazyColumn(
                    modifier = Modifier.fillMaxSize(),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    itemsIndexed(records, key = { _, item -> item.id }) { index, item ->
                        val isExpanded = expandedId == item.id
                        val showPassword = !settings.maskInList || isExpanded
                        val plain = if (showPassword) vm.decrypt(item.encryptedData) else null

                        androidx.compose.material3.Card(
                            modifier = Modifier.fillMaxWidth(),
                        ) {
                            Column(modifier = Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                    Text(item.siteName, style = MaterialTheme.typography.titleMedium)
                                    Row {
                                        IconButton(onClick = { onOpenEdit(item.id) }) {
                                            Icon(Icons.Filled.Edit, contentDescription = null)
                                        }
                                        IconButton(onClick = { pendingDelete = item }) {
                                            Icon(Icons.Filled.Delete, contentDescription = null)
                                        }
                                    }
                                }

                                Text(
                                    text = when {
                                        !showPassword -> "••••••"
                                        plain != null -> plain
                                        else -> "Hata"
                                    },
                                    style = MaterialTheme.typography.bodyMedium,
                                    color = if (showPassword) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant
                                )

                                Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                                    Row {
                                        IconButton(
                                            onClick = {
                                                val pass = vm.decrypt(item.encryptedData)
                                                if (pass != null) {
                                                    // Process-scoped clear survives leaving this screen.
                                                    container.clipboardGuard.copySecret("password", pass)
                                                    scope.launch {
                                                        snackbarHostState.showSnackbar("Kopyalandı")
                                                    }
                                                }
                                            }
                                        ) {
                                            Icon(Icons.Filled.ContentCopy, contentDescription = null)
                                        }

                                        if (settings.maskInList) {
                                            IconButton(onClick = { vm.toggleExpanded(item.id) }) {
                                                Icon(
                                                    if (isExpanded) Icons.Filled.VisibilityOff else Icons.Filled.RemoveRedEye,
                                                    contentDescription = null
                                                )
                                            }
                                        }
                                    }

                                    if (reorderMode && search.isBlank()) {
                                        Row {
                                            IconButton(onClick = { vm.moveUp(index) }) {
                                                Icon(Icons.Filled.ArrowUpward, contentDescription = null)
                                            }
                                            IconButton(onClick = { vm.moveDown(index) }) {
                                                Icon(Icons.Filled.ArrowDownward, contentDescription = null)
                                            }
                                        }
                                    } else {
                                        Spacer(modifier = Modifier.padding(0.dp))
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}

