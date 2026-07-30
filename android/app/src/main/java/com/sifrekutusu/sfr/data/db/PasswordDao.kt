package com.sifrekutusu.sfr.data.db

import androidx.room.Dao
import androidx.room.Delete
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Transaction
import androidx.room.Update
import kotlinx.coroutines.flow.Flow

@Dao
interface PasswordDao {
    @Query("SELECT * FROM password_records WHERE deleted = 0 ORDER BY sortOrder ASC")
    fun observeActive(): Flow<List<PasswordRecord>>

    @Query("SELECT * FROM password_records WHERE deleted = 1 ORDER BY deletedAt DESC")
    fun observeDeleted(): Flow<List<PasswordRecord>>

    @Query("SELECT * FROM password_records WHERE id = :id LIMIT 1")
    suspend fun getById(id: String): PasswordRecord?

    @Query("SELECT * FROM password_records")
    suspend fun getAllIncludingDeleted(): List<PasswordRecord>

    @Query("SELECT COUNT(*) FROM password_records WHERE deleted = 0")
    suspend fun count(): Int

    @Query("SELECT MAX(sortOrder) FROM password_records WHERE deleted = 0")
    suspend fun maxSortOrder(): Int?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsert(record: PasswordRecord)

    @Update
    suspend fun update(record: PasswordRecord)

    @Transaction
    suspend fun updateAll(records: List<PasswordRecord>) {
        records.forEach { update(it) }
    }

    @Delete
    suspend fun delete(record: PasswordRecord)

    @Query("DELETE FROM password_records WHERE deleted = 1 AND deletedAt IS NOT NULL AND deletedAt < :threshold")
    suspend fun purgeDeletedBefore(threshold: Long)

    @Query("DELETE FROM password_records WHERE deleted = 1")
    suspend fun purgeAllDeleted()

    @Query("DELETE FROM password_records")
    suspend fun deleteAll()
}
