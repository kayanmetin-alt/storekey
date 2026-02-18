package com.sifrekutusu.sfr.data.repo

import com.sifrekutusu.sfr.data.crypto.CryptoManager
import com.sifrekutusu.sfr.data.db.PasswordDao
import com.sifrekutusu.sfr.data.db.PasswordRecord
import kotlinx.coroutines.flow.Flow

class VaultRepository(
    private val passwordDao: PasswordDao,
    private val cryptoManager: CryptoManager,
) {
    val recordsFlow: Flow<List<PasswordRecord>> = passwordDao.observeAll()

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

    suspend fun updateRecord(
        record: PasswordRecord,
        newSiteName: String,
        newPlainPassword: String,
        keepOld: Boolean,
    ) {
        val newEnc = encrypt(newPlainPassword)
        val newPast = if (keepOld) record.pastEncrypted + record.encryptedData else record.pastEncrypted
        val updated = record.copy(
            siteName = newSiteName,
            encryptedData = newEnc,
            updatedAt = System.currentTimeMillis(),
            pastEncrypted = newPast,
        )
        passwordDao.update(updated)
    }

    suspend fun deleteRecord(record: PasswordRecord) {
        passwordDao.delete(record)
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

