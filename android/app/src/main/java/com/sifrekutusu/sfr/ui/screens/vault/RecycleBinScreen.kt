package com.sifrekutusu.sfr.ui.screens.vault

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.sifrekutusu.sfr.ui.LocalAppContainer
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun RecycleBinScreen(
    onDone: () -> Unit,
) {
    val container = LocalAppContainer.current
    val vm: VaultViewModel = viewModel(factory = VaultViewModelFactory(container))
    val deleted by vm.deletedRecords.collectAsStateWithLifecycle()
    var confirmEmpty by remember { mutableStateOf(false) }

    LaunchedEffect(Unit) {
        vm.purgeExpiredDeleted()
    }

    if (confirmEmpty) {
        AlertDialog(
            onDismissRequest = { confirmEmpty = false },
            title = { Text("Çöp Kutusunu Boşalt") },
            text = {
                Text("Silinen tüm şifreler kalıcı olarak silinecektir. Bu işlem geri alınamaz.")
            },
            confirmButton = {
                TextButton(
                    onClick = {
                        vm.emptyRecycleBin()
                        confirmEmpty = false
                    }
                ) { Text("Boşalt") }
            },
            dismissButton = {
                TextButton(onClick = { confirmEmpty = false }) { Text("İptal") }
            },
        )
    }

    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text("Geri Dönüşüm Kutusu") },
                navigationIcon = {
                    IconButton(onClick = onDone) {
                        Icon(Icons.AutoMirrored.Filled.ArrowBack, contentDescription = null)
                    }
                },
                actions = {
                    if (deleted.isNotEmpty()) {
                        TextButton(onClick = { confirmEmpty = true }) {
                            Text("Boşalt")
                        }
                    }
                }
            )
        }
    ) { padding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .padding(12.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text(
                text = "Silinen şifreler 30 gün içinde geri yüklenebilir. Bu süre sonunda kalıcı olarak silinir.",
                style = MaterialTheme.typography.bodySmall,
                color = MaterialTheme.colorScheme.onSurfaceVariant,
            )

            if (deleted.isEmpty()) {
                Text("Çöp Kutusu Boş", style = MaterialTheme.typography.bodyLarge)
            } else {
                val dateFormat = remember {
                    SimpleDateFormat("d MMM yyyy", Locale("tr"))
                }
                LazyColumn(
                    modifier = Modifier.fillMaxSize(),
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    items(deleted, key = { it.id }) { item ->
                        androidx.compose.material3.Card(
                            modifier = Modifier.fillMaxWidth(),
                        ) {
                            Row(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .padding(12.dp),
                                horizontalArrangement = Arrangement.SpaceBetween,
                            ) {
                                Column(
                                    modifier = Modifier.weight(1f),
                                    verticalArrangement = Arrangement.spacedBy(4.dp),
                                ) {
                                    Text(item.siteName, style = MaterialTheme.typography.titleMedium)
                                    item.deletedAt?.let { ts ->
                                        Text(
                                            text = dateFormat.format(Date(ts)),
                                            style = MaterialTheme.typography.bodySmall,
                                            color = MaterialTheme.colorScheme.onSurfaceVariant,
                                        )
                                    }
                                }
                                TextButton(onClick = { vm.restore(item) }) {
                                    Text("Geri Yükle")
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
