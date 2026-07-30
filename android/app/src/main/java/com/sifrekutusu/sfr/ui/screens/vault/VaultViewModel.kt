package com.sifrekutusu.sfr.ui.screens.vault

import androidx.lifecycle.ViewModel
import androidx.lifecycle.viewModelScope
import com.sifrekutusu.sfr.data.db.PasswordRecord
import com.sifrekutusu.sfr.data.repo.VaultRepository
import com.sifrekutusu.sfr.data.settings.SettingsRepository
import com.sifrekutusu.sfr.data.settings.SettingsState
import com.sifrekutusu.sfr.util.AppConstants
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.map
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.launch

class VaultViewModel(
    private val vaultRepository: VaultRepository,
    private val settingsRepository: SettingsRepository,
) : ViewModel() {
    val settings: StateFlow<SettingsState> = settingsRepository.settingsFlow
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), SettingsState())

    val records: StateFlow<List<PasswordRecord>> = vaultRepository.recordsFlow
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    val deletedRecords: StateFlow<List<PasswordRecord>> = vaultRepository.deletedRecordsFlow
        .map { list ->
            val threshold = System.currentTimeMillis() - AppConstants.RECYCLE_BIN_RETENTION_MS
            list.filter { (it.deletedAt ?: 0L) >= threshold }
        }
        .stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    private val _search = MutableStateFlow("")
    val search: StateFlow<String> = _search.asStateFlow()

    private val _expandedId = MutableStateFlow<String?>(null)
    val expandedId: StateFlow<String?> = _expandedId.asStateFlow()

    private val _reorderMode = MutableStateFlow(false)
    val reorderMode: StateFlow<Boolean> = _reorderMode.asStateFlow()

    val filtered: StateFlow<List<PasswordRecord>> = combine(records, _search) { list, q ->
        if (q.isBlank()) list else list.filter { it.siteName.contains(q, ignoreCase = true) }
    }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), emptyList())

    init {
        viewModelScope.launch { vaultRepository.purgeExpiredDeleted() }
    }

    fun setSearch(value: String) {
        _search.value = value
    }

    fun toggleReorderMode() {
        _reorderMode.value = !_reorderMode.value
    }

    fun toggleExpanded(id: String) {
        _expandedId.value = if (_expandedId.value == id) null else id
    }

    fun decrypt(encrypted: String): String? = vaultRepository.decrypt(encrypted)

    fun delete(record: PasswordRecord) {
        viewModelScope.launch { vaultRepository.deleteRecord(record) }
    }

    fun restore(record: PasswordRecord) {
        viewModelScope.launch { vaultRepository.restoreRecord(record) }
    }

    fun emptyRecycleBin() {
        viewModelScope.launch { vaultRepository.emptyRecycleBin() }
    }

    fun purgeExpiredDeleted() {
        viewModelScope.launch { vaultRepository.purgeExpiredDeleted() }
    }

    fun moveUp(index: Int) {
        val list = filtered.value.toMutableList()
        if (index <= 0 || index >= list.size) return
        val tmp = list[index - 1]
        list[index - 1] = list[index]
        list[index] = tmp
        viewModelScope.launch { vaultRepository.updateSortOrders(list) }
    }

    fun moveDown(index: Int) {
        val list = filtered.value.toMutableList()
        if (index < 0 || index >= list.size - 1) return
        val tmp = list[index + 1]
        list[index + 1] = list[index]
        list[index] = tmp
        viewModelScope.launch { vaultRepository.updateSortOrders(list) }
    }
}
