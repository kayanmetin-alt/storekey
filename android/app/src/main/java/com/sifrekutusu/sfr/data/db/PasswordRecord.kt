package com.sifrekutusu.sfr.data.db

import androidx.room.Entity
import androidx.room.PrimaryKey
import java.util.UUID

@Entity(tableName = "password_records")
data class PasswordRecord(
    @PrimaryKey val id: String = UUID.randomUUID().toString(),
    val siteName: String,
    val encryptedData: String,
    val updatedAt: Long,
    val pastEncrypted: List<String> = emptyList(),
    val sortOrder: Int = 0,
    val deleted: Boolean = false,
    val deletedAt: Long? = null,
)
