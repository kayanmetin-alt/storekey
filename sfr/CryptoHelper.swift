//
//  CryptoHelper.swift
//  sfr
//
//  Faz B: random vault key + password/recovery wrap (PBKDF2-HMAC-SHA256).
//

import Foundation
import CryptoKit
import Security
import SwiftData
import CommonCrypto

// MARK: - Vault envelope (Keychain)

struct VaultEnvelope: Codable, Equatable {
    static let currentVersion = 2

    var version: Int
    var iterations: Int
    var passwordSalt: Data
    var recoverySalt: Data
    var wrappedVaultKeyPassword: Data
    var wrappedVaultKeyRecovery: Data
}

// MARK: - Crypto Helper

final class CryptoHelper {
    static let shared = CryptoHelper()

    private init() {}

    private let envelopeTag = KeychainTags.vaultEnvelopeTag
    private let vaultKeyCacheTag = KeychainTags.vaultKeyCacheTag
    private let legacyUserPassTag = KeychainTags.userPassTag
    private let legacyMasterKeyTag = KeychainTags.masterKeyTag
    private let pendingPasswordTag = KeychainTags.pendingPasswordTag

    private var sessionKey: SymmetricKey?
    private let keychainAccessControl = kSecAttrAccessibleWhenUnlockedThisDeviceOnly

    // MARK: - Session

    func clearSession() {
        sessionKey = nil
    }

    func hasSession() -> Bool { sessionKey != nil }

    /// Test / internal: set session from an already-known vault key.
    func setSession(vaultKey: SymmetricKey) {
        sessionKey = vaultKey
    }

    // MARK: - Account presence

    func hasExistingAccount() -> Bool {
        if loadEnvelope() != nil { return true }
        if (try? readKeychainData(account: legacyUserPassTag)) != nil { return true }
        return hasLegacyRandomKey()
    }

    func hasCachedVaultKey() -> Bool {
        (try? readKeychainData(account: vaultKeyCacheTag)) != nil
    }

    // MARK: - Setup (new vault)

    func createVault(password: String, recoveryAnswer: String) throws {
        let vaultKey = SymmetricKey(size: .bits256)
        let passwordSalt = randomSalt()
        let recoverySalt = randomSalt()
        let iterations = KeyDerivation.pbkdf2Iterations

        let pwKEK = try pbkdf2(password: password, salt: passwordSalt, iterations: iterations)
        let recKEK = try pbkdf2(password: recoveryAnswer, salt: recoverySalt, iterations: iterations)

        let envelope = VaultEnvelope(
            version: VaultEnvelope.currentVersion,
            iterations: iterations,
            passwordSalt: passwordSalt,
            recoverySalt: recoverySalt,
            wrappedVaultKeyPassword: try wrapKey(vaultKey, with: pwKEK),
            wrappedVaultKeyRecovery: try wrapKey(vaultKey, with: recKEK)
        )
        try saveEnvelope(envelope)
        try cacheVaultKey(vaultKey)
        deleteLegacyPlaintextPassword()
        clearLegacyRecoveryAnswerFromDefaults()
        sessionKey = vaultKey
    }

    // MARK: - Unlock

    /// Password unlock. Migrates legacy password-derived vaults when needed.
    func unlock(withPassword password: String, context: ModelContext?) throws {
        if let envelope = loadEnvelope() {
            let kek = try pbkdf2(
                password: password,
                salt: envelope.passwordSalt,
                iterations: envelope.iterations
            )
            let vaultKey = try unwrapKey(envelope.wrappedVaultKeyPassword, with: kek)
            sessionKey = vaultKey
            try cacheVaultKey(vaultKey)
            return
        }

        // Legacy v1: plaintext password in Keychain + password-derived record keys
        guard let legacyPassData = try? readKeychainData(account: legacyUserPassTag),
              let legacyPass = String(data: legacyPassData, encoding: .utf8) else {
            throw CryptoError.authenticationFailed
        }
        guard password == legacyPass else {
            throw CryptoError.authenticationFailed
        }

        let oldKey = try legacyDeriveKey(from: password)
        sessionKey = oldKey
        if let context {
            try migrateLegacyPasswordDerivedVault(
                context: context,
                password: password,
                oldKey: oldKey,
                recoveryAnswer: SettingsManager.shared.guvenlikCevabi
            )
        }
    }

    /// After biometric success — use cached vault key (never stores master password).
    func unlockWithCachedVaultKey() throws {
        guard let data = try readKeychainData(account: vaultKeyCacheTag) else {
            throw CryptoError.authenticationFailed
        }
        sessionKey = SymmetricKey(data: data)
    }

    // MARK: - Verify helpers (no plaintext password store)

    func verifyPassword(_ password: String) -> Bool {
        guard let envelope = loadEnvelope() else {
            if let data = try? readKeychainData(account: legacyUserPassTag),
               let legacy = String(data: data, encoding: .utf8) {
                return password == legacy
            }
            return false
        }
        do {
            let kek = try pbkdf2(password: password, salt: envelope.passwordSalt, iterations: envelope.iterations)
            _ = try unwrapKey(envelope.wrappedVaultKeyPassword, with: kek)
            return true
        } catch {
            return false
        }
    }

    func verifyRecoveryAnswer(_ answer: String) -> Bool {
        // Only envelope unwrap counts. Legacy plaintext answers must not green-light
        // recovery UI when resetPasswordWithRecovery still requires an envelope.
        guard let envelope = loadEnvelope() else { return false }
        do {
            let kek = try pbkdf2(password: answer, salt: envelope.recoverySalt, iterations: envelope.iterations)
            _ = try unwrapKey(envelope.wrappedVaultKeyRecovery, with: kek)
            return true
        } catch {
            return false
        }
    }

    // MARK: - Password change (re-wrap only; vault key unchanged)

    func changePassword(oldPassword: String, newPassword: String) throws {
        guard let envelope = loadEnvelope() else {
            throw CryptoError.migrationFailed
        }
        let oldKEK = try pbkdf2(password: oldPassword, salt: envelope.passwordSalt, iterations: envelope.iterations)
        let vaultKey = try unwrapKey(envelope.wrappedVaultKeyPassword, with: oldKEK)

        let newSalt = randomSalt()
        let newKEK = try pbkdf2(password: newPassword, salt: newSalt, iterations: envelope.iterations)
        var updated = envelope
        updated.passwordSalt = newSalt
        updated.wrappedVaultKeyPassword = try wrapKey(vaultKey, with: newKEK)
        try saveEnvelope(updated)
        try cacheVaultKey(vaultKey)
        sessionKey = vaultKey
        deleteLegacyPlaintextPassword()
    }

    /// Recovery reset: unwrap with recovery answer, re-wrap with new password. No record re-encrypt.
    func resetPasswordWithRecovery(answer: String, newPassword: String) throws {
        guard let envelope = loadEnvelope() else {
            // Legacy path: need old password material — not available; fail closed
            throw CryptoError.migrationFailed
        }
        let recKEK = try pbkdf2(password: answer, salt: envelope.recoverySalt, iterations: envelope.iterations)
        let vaultKey = try unwrapKey(envelope.wrappedVaultKeyRecovery, with: recKEK)

        let newSalt = randomSalt()
        let newKEK = try pbkdf2(password: newPassword, salt: newSalt, iterations: envelope.iterations)
        var updated = envelope
        updated.passwordSalt = newSalt
        updated.wrappedVaultKeyPassword = try wrapKey(vaultKey, with: newKEK)
        try saveEnvelope(updated)
        try cacheVaultKey(vaultKey)
        sessionKey = vaultKey
        deleteLegacyPlaintextPassword()
    }

    // MARK: - Encrypt / decrypt (session vault key)

    func encrypt(_ text: String) throws -> String {
        try encrypt(text, with: getSymmetricKey())
    }

    func decrypt(_ base64String: String) throws -> String {
        try decrypt(base64String, with: getSymmetricKey())
    }

    func encrypt(_ text: String, with key: SymmetricKey) throws -> String {
        guard let data = text.data(using: .utf8) else { throw CryptoError.invalidData }
        let sealedBox = try AES.GCM.seal(data, using: key)
        guard let combined = sealedBox.combined else {
            throw CryptoError.encryptionFailed(NSError(domain: "CryptoHelper", code: -1))
        }
        return combined.base64EncodedString()
    }

    func decrypt(_ base64String: String, with key: SymmetricKey) throws -> String {
        guard let data = Data(base64Encoded: base64String) else { throw CryptoError.invalidData }
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        let decryptedData = try AES.GCM.open(sealedBox, using: key)
        guard let text = String(data: decryptedData, encoding: .utf8) else {
            throw CryptoError.decryptionFailed(NSError(domain: "CryptoHelper", code: -1))
        }
        return text
    }

    // MARK: - KDF (public for tests)

    func pbkdf2(password: String, salt: Data, iterations: Int) throws -> SymmetricKey {
        guard let passwordData = password.data(using: .utf8) else {
            throw CryptoError.invalidData
        }
        var derived = Data(count: kCCKeySizeAES256)
        let status = derived.withUnsafeMutableBytes { derivedBytes in
            salt.withUnsafeBytes { saltBytes in
                passwordData.withUnsafeBytes { passwordBytes in
                    CCKeyDerivationPBKDF(
                        CCPBKDFAlgorithm(kCCPBKDF2),
                        passwordBytes.bindMemory(to: Int8.self).baseAddress,
                        passwordData.count,
                        saltBytes.bindMemory(to: UInt8.self).baseAddress,
                        salt.count,
                        CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
                        UInt32(iterations),
                        derivedBytes.bindMemory(to: UInt8.self).baseAddress,
                        kCCKeySizeAES256
                    )
                }
            }
        }
        guard status == kCCSuccess else { throw CryptoError.keyGenerationFailed }
        return SymmetricKey(data: derived)
    }

    /// Legacy v1 KDF (static salt, iterated SHA-256) — migration only / tests.
    func legacyDeriveKey(from password: String) throws -> SymmetricKey {
        guard let passwordData = password.data(using: .utf8),
              let saltData = KeyDerivation.legacyStaticSalt.data(using: .utf8) else {
            throw CryptoError.invalidData
        }
        var data = passwordData + saltData
        for _ in 0..<KeyDerivation.legacyIterations {
            data = Data(SHA256.hash(data: data))
        }
        return SymmetricKey(data: data.prefix(32))
    }

    // MARK: - Reset

    func resetKeychain() {
        clearSession()
        for tag in [
            envelopeTag, vaultKeyCacheTag, legacyUserPassTag,
            legacyMasterKeyTag, pendingPasswordTag
        ] {
            deleteKeychain(account: tag)
        }
    }

    // MARK: - Pending password recovery (legacy no-op cleanup)

    func recoverPendingPasswordChangeIfNeeded(context: ModelContext) {
        // v2 password change does not leave pending plaintext; clear any leftover.
        deleteKeychain(account: pendingPasswordTag)
        _ = context
    }

    /// Kept for call-site compatibility during list open — v2 needs no random-key migration here.
    func runMigrationIfNeeded(context: ModelContext) throws {
        // Random legacy master key → already handled if still present during unlock migrate.
        if hasLegacyRandomKey(), let vaultKey = sessionKey {
            try migrateRecords(context: context, from: { try decryptWithLegacyRandomKey($0) }, to: vaultKey)
            deleteLegacyRandomKey()
        }
    }

    // MARK: - Private: wrap / unwrap

    private func wrapKey(_ key: SymmetricKey, with kek: SymmetricKey) throws -> Data {
        let raw = key.withUnsafeBytes { Data($0) }
        let sealed = try AES.GCM.seal(raw, using: kek)
        guard let combined = sealed.combined else {
            throw CryptoError.encryptionFailed(NSError(domain: "CryptoHelper", code: -2))
        }
        return combined
    }

    private func unwrapKey(_ wrapped: Data, with kek: SymmetricKey) throws -> SymmetricKey {
        do {
            let box = try AES.GCM.SealedBox(combined: wrapped)
            let raw = try AES.GCM.open(box, using: kek)
            return SymmetricKey(data: raw)
        } catch {
            throw CryptoError.authenticationFailed
        }
    }

    private func getSymmetricKey() throws -> SymmetricKey {
        guard let key = sessionKey else {
            throw CryptoError.keychainError(errSecAuthFailed)
        }
        return key
    }

    private func randomSalt() -> Data {
        var bytes = [UInt8](repeating: 0, count: KeyDerivation.saltLength)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        precondition(status == errSecSuccess)
        return Data(bytes)
    }

    // MARK: - Migration legacy → v2

    /// Crash-safe: keep existing key material as the vault key (no re-encrypt).
    /// Envelope is written before deleting legacy plaintext secrets.
    private func migrateLegacyPasswordDerivedVault(
        context: ModelContext,
        password: String,
        oldKey: SymmetricKey,
        recoveryAnswer: String
    ) throws {
        _ = context // records already decrypt with oldKey; no rewrite
        let vaultKey = oldKey
        let answer = recoveryAnswer.isEmpty ? password : recoveryAnswer
        let passwordSalt = randomSalt()
        let recoverySalt = randomSalt()
        let iterations = KeyDerivation.pbkdf2Iterations
        let pwKEK = try pbkdf2(password: password, salt: passwordSalt, iterations: iterations)
        let recKEK = try pbkdf2(password: answer, salt: recoverySalt, iterations: iterations)

        let envelope = VaultEnvelope(
            version: VaultEnvelope.currentVersion,
            iterations: iterations,
            passwordSalt: passwordSalt,
            recoverySalt: recoverySalt,
            wrappedVaultKeyPassword: try wrapKey(vaultKey, with: pwKEK),
            wrappedVaultKeyRecovery: try wrapKey(vaultKey, with: recKEK)
        )
        // Durable envelope first — only then drop legacy plaintext password/answer.
        try saveEnvelope(envelope)
        try cacheVaultKey(vaultKey)
        deleteLegacyPlaintextPassword()
        clearLegacyRecoveryAnswerFromDefaults()
        sessionKey = vaultKey
    }

    private func migrateRecords(
        context: ModelContext,
        from decryptFn: (String) throws -> String,
        to newKey: SymmetricKey
    ) throws {
        let descriptor = FetchDescriptor<SifreKaydi>()
        let kayitlar = try context.fetch(descriptor)
        var prepared: [(SifreKaydi, String, [String])] = []
        for kayit in kayitlar {
            let plain = try decryptFn(kayit.sifreliVeri)
            let cipher = try encrypt(plain, with: newKey)
            var history: [String] = []
            for eski in kayit.gecmisSifreler {
                let p = try decryptFn(eski)
                history.append(try encrypt(p, with: newKey))
            }
            prepared.append((kayit, cipher, history))
        }
        for (kayit, cipher, history) in prepared {
            kayit.sifreliVeri = cipher
            kayit.gecmisSifreler = history
        }
        try context.save()
    }

    private func decryptWithLegacyRandomKey(_ base64: String) throws -> String {
        let key = try getLegacyRandomKey()
        return try decrypt(base64, with: key)
    }

    // MARK: - Keychain I/O

    private func saveEnvelope(_ envelope: VaultEnvelope) throws {
        let data = try JSONEncoder().encode(envelope)
        try writeKeychainData(data, account: envelopeTag)
    }

    private func loadEnvelope() -> VaultEnvelope? {
        guard let data = try? readKeychainData(account: envelopeTag) else { return nil }
        return try? JSONDecoder().decode(VaultEnvelope.self, from: data)
    }

    private func cacheVaultKey(_ key: SymmetricKey) throws {
        let raw = key.withUnsafeBytes { Data($0) }
        try writeKeychainData(raw, account: vaultKeyCacheTag)
    }

    private func writeKeychainData(_ data: Data, account: String) throws {
        deleteKeychain(account: account)
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: keychainAccessControl
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else { throw CryptoError.keychainError(status) }
    }

    private func readKeychainData(account: String) throws -> Data? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = item as? Data else {
            throw CryptoError.keychainError(status)
        }
        return data
    }

    private func deleteKeychain(account: String) {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: account
        ]
        SecItemDelete(q as CFDictionary)
    }

    private func deleteLegacyPlaintextPassword() {
        deleteKeychain(account: legacyUserPassTag)
    }

    private func clearLegacyRecoveryAnswerFromDefaults() {
        UserDefaults.standard.removeObject(forKey: UserDefaultsKeys.guvenlikCevabi)
        SettingsManager.shared.clearRecoveryAnswerLocalOnly()
    }

    private func hasLegacyRandomKey() -> Bool {
        (try? readKeychainData(account: legacyMasterKeyTag)) != nil
    }

    private func getLegacyRandomKey() throws -> SymmetricKey {
        guard let data = try readKeychainData(account: legacyMasterKeyTag) else {
            throw CryptoError.keychainError(errSecItemNotFound)
        }
        return SymmetricKey(data: data)
    }

    private func deleteLegacyRandomKey() {
        deleteKeychain(account: legacyMasterKeyTag)
    }
}
