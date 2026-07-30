package com.sifrekutusu.sfr.data.repo

import com.sifrekutusu.sfr.data.crypto.CryptoManager
import com.sifrekutusu.sfr.data.db.PasswordDao
import com.sifrekutusu.sfr.data.db.PasswordRecord
import com.sifrekutusu.sfr.util.AppConstants
import kotlinx.coroutines.flow.Flow

class VaultRepository(
    private val passwordDao: PasswordDao,
    private val cryptoManager: CryptoManager,
) {
    val recordsFlow: Flow<List<PasswordRecord>> = passwordDao.observeActive()
    val deletedRecordsFlow: Flow<List<PasswordRecord>> = passwordDao.observeDeleted()

    fun decrypt(encrypted: String): String? {
        return try {
            cryptoManager.decrypt(encrypted)
        } catch (_: Throwable) {
            null
        }
    }

    fun encrypt(plain: String): String {
        return cryptoManager.encrypt(plain)
    }

    suspend fun addRecord(siteName: String, plainPassword: String) {
        val nextOrder = (passwordDao.maxSortOrder() ?: -1) + 1
        val enc = encrypt(plainPassword)
        val record = PasswordRecord(
            siteName = siteName,
            encryptedData = enc,
            updatedAt = System.currentTimeMillis(),
            sortOrder = nextOrder,
        )
        passwordDao.upsert(record)
    }

    suspend fun getById(id: String): PasswordRecord? = passwordDao.getById(id)

    /**
     * Updates site name and optionally password.
     * When [newPlainPassword] is blank, ciphertext is left unchanged (rename-only / keepOld UX).
     */
    suspend fun updateRecord(
        record: PasswordRecord,
        newSiteName: String,
        newPlainPassword: String,
        keepOld: Boolean,
    ) {
        val passwordChanged = newPlainPassword.isNotBlank()
        val newEnc = if (passwordChanged) encrypt(newPlainPassword) else record.encryptedData
        val newPast = if (passwordChanged && keepOld) {
            record.pastEncrypted + record.encryptedData
        } else {
            record.pastEncrypted
        }
        val updated = record.copy(
            siteName = newSiteName,
            encryptedData = newEnc,
            updatedAt = System.currentTimeMillis(),
            pastEncrypted = newPast,
        )
        passwordDao.update(updated)
    }

    suspend fun deleteRecord(record: PasswordRecord) {
        passwordDao.update(
            record.copy(
                deleted = true,
                deletedAt = System.currentTimeMillis(),
            )
        )
    }

    suspend fun restoreRecord(record: PasswordRecord) {
        val nextOrder = (passwordDao.maxSortOrder() ?: -1) + 1
        passwordDao.update(
            record.copy(
                deleted = false,
                deletedAt = null,
                sortOrder = nextOrder,
            )
        )
    }

    suspend fun purgeExpiredDeleted(
        retentionMs: Long = AppConstants.RECYCLE_BIN_RETENTION_MS,
    ) {
        val threshold = System.currentTimeMillis() - retentionMs
        passwordDao.purgeDeletedBefore(threshold)
    }

    suspend fun emptyRecycleBin() {
        passwordDao.purgeAllDeleted()
    }

    suspend fun deleteAll() {
        passwordDao.deleteAll()
    }

    suspend fun updateSortOrders(orderedRecords: List<PasswordRecord>) {
        orderedRecords.forEachIndexed { index, rec ->
            if (rec.sortOrder != index) {
                passwordDao.update(rec.copy(sortOrder = index))
            }
        }
    }
}
