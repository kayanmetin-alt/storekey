package com.sifrekutusu.sfr.data.db

import androidx.room.Dao
import androidx.room.Delete
import androidx.room.Insert
import androidx.room.OnConflictStrategy
import androidx.room.Query
import androidx.room.Update
import kotlinx.coroutines.flow.Flow

@Dao
interface PasswordDao {
    @Query("SELECT * FROM password_records ORDER BY sortOrder ASC")
    fun observeAll(): Flow<List<PasswordRecord>>

    @Query("SELECT * FROM password_records WHERE id = :id LIMIT 1")
    suspend fun getById(id: String): PasswordRecord?

    @Query("SELECT COUNT(*) FROM password_records")
    suspend fun count(): Int

    @Query("SELECT MAX(sortOrder) FROM password_records")
    suspend fun maxSortOrder(): Int?

    @Insert(onConflict = OnConflictStrategy.REPLACE)
    suspend fun upsert(record: PasswordRecord)

    @Update
    suspend fun update(record: PasswordRecord)

    @Delete
    suspend fun delete(record: PasswordRecord)

    @Query("DELETE FROM password_records")
    suspend fun deleteAll()
}

