package com.sifrekutusu.sfr.data.crypto

/**
 * Versioned vault wrap envelope (Faz B).
 * Ciphertext in Room is encrypted with [vaultKey]; password/recovery only wrap that key.
 */
data class VaultEnvelope(
    val version: Int = CURRENT_VERSION,
    val iterations: Int,
    val passwordSaltB64: String,
    val recoverySaltB64: String,
    val wrappedVaultKeyPasswordB64: String,
    val wrappedVaultKeyRecoveryB64: String,
) {
    companion object {
        const val CURRENT_VERSION = 2
    }
}
