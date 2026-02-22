//
//  CryptoHelper.swift
//  sfr
//
//  Cryptographic operations and keychain management
//  Master key is derived from user password for iCloud sync across devices.
//

import Foundation
import CryptoKit
import Security
import SwiftData

// MARK: - Crypto Helper
class CryptoHelper {
    static let shared = CryptoHelper()
    
    private init() {}
    
    // MARK: - Private Properties
    private let masterKeyTag = KeychainTags.masterKeyTag
    private let userPassTag = KeychainTags.userPassTag
    private let pendingPasswordTag = KeychainTags.pendingPasswordTag
    
    /// Session'da tutulan key - kasa açıkken bellekte, kilitlenince temizlenir
    private var sessionKey: SymmetricKey?
    
    // MARK: - Keychain Access Control
    private let keychainAccessControl = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    
    // MARK: - Session Management
    
    /// Paroladan key türetir ve session'a set eder (giriş sonrası)
    func setSession(fromPassword password: String) {
        sessionKey = deriveKey(from: password)
    }
    
    /// Session key'i temizler (kilitlenme / arka plan)
    func clearSession() {
        sessionKey = nil
    }
    
    // MARK: - Key Derivation
    
    /// Paroladan PBKDF2-benzeri key türetir (aynı parola = aynı key, cihazlar arası uyum)
    func deriveKey(from password: String) -> SymmetricKey {
        guard let passwordData = password.data(using: .utf8),
              let saltData = KeyDerivation.salt.data(using: .utf8) else {
            return SymmetricKey(size: .bits256)
        }
        
        var data = passwordData + saltData
        for _ in 0..<KeyDerivation.iterations {
            data = Data(SHA256.hash(data: data))
        }
        let keyData = data.prefix(32)
        return SymmetricKey(data: keyData)
    }
    
    // MARK: - Keychain Operations
    
    func resetKeychain() {
        clearSession()
        for tag in [userPassTag, masterKeyTag, pendingPasswordTag] {
            let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: tag]
            SecItemDelete(q as CFDictionary)
        }
    }
    
    func saveUserPassword(_ pass: String) throws {
        guard let data = pass.data(using: .utf8) else {
            throw CryptoError.invalidData
        }
        
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: userPassTag
        ]
        SecItemDelete(deleteQuery as CFDictionary)
        
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: userPassTag,
            kSecValueData as String: data,
            kSecAttrAccessible as String: keychainAccessControl
        ]
        
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw CryptoError.keychainError(status)
        }
    }
    
    func getUserPassword() throws -> String {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: userPassTag,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        
        guard status == errSecSuccess else {
            throw CryptoError.keychainError(status)
        }
        
        guard let data = item as? Data,
              let pass = String(data: data, encoding: .utf8) else {
            throw CryptoError.invalidData
        }
        
        return pass
    }
    
    // MARK: - Legacy Key (Migration)
    
    /// Keychain'de mevcut hesap var mı? (Parola veya legacy key)
    func hasExistingAccount() -> Bool {
        if (try? getUserPassword()) != nil { return true }
        return hasLegacyKey()
    }
    
    /// Eski rastgele key var mı? (Migrasyon için)
    func hasLegacyKey() -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: masterKeyTag,
            kSecReturnData as String: true
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        return status == errSecSuccess && (item as? Data) != nil
    }
    
    /// Eski key ile decrypt (migrasyon için)
    func decryptWithLegacyKey(_ base64String: String) throws -> String {
        guard let data = Data(base64Encoded: base64String) else {
            throw CryptoError.invalidData
        }
        let key = try getLegacyKey()
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        let decryptedData = try AES.GCM.open(sealedBox, using: key)
        guard let text = String(data: decryptedData, encoding: .utf8) else {
            throw CryptoError.decryptionFailed(NSError(domain: "CryptoHelper", code: -1, userInfo: nil))
        }
        return text
    }
    
    /// Belirli bir key ile decrypt (parola değişikliği için)
    func decrypt(_ base64String: String, with key: SymmetricKey) throws -> String {
        guard let data = Data(base64Encoded: base64String) else {
            throw CryptoError.invalidData
        }
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        let decryptedData = try AES.GCM.open(sealedBox, using: key)
        guard let text = String(data: decryptedData, encoding: .utf8) else {
            throw CryptoError.decryptionFailed(NSError(domain: "CryptoHelper", code: -1, userInfo: nil))
        }
        return text
    }
    
    /// Belirli bir key ile encrypt (migrasyon / parola değişikliği için)
    func encrypt(_ text: String, with key: SymmetricKey) throws -> String {
        guard let data = text.data(using: .utf8) else {
            throw CryptoError.invalidData
        }
        let sealedBox = try AES.GCM.seal(data, using: key)
        guard let combined = sealedBox.combined else {
            throw CryptoError.encryptionFailed(NSError(domain: "CryptoHelper", code: -1, userInfo: nil))
        }
        return combined.base64EncodedString()
    }
    
    private func getLegacyKey() throws -> SymmetricKey {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: masterKeyTag,
            kSecReturnData as String: true
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else {
            throw CryptoError.keychainError(status)
        }
        return SymmetricKey(data: data)
    }
    
    /// Legacy key'i siler (migrasyon sonrası)
    func deleteLegacyKey() {
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: masterKeyTag
        ]
        SecItemDelete(deleteQuery as CFDictionary)
    }
    
    // MARK: - Encryption/Decryption (Session Key)
    
    func encrypt(_ text: String) throws -> String {
        let key = try getSymmetricKey()
        return try encrypt(text, with: key)
    }
    
    func decrypt(_ base64String: String) throws -> String {
        guard let data = Data(base64Encoded: base64String) else {
            throw CryptoError.invalidData
        }
        let key = try getSymmetricKey()
        let sealedBox = try AES.GCM.SealedBox(combined: data)
        let decryptedData = try AES.GCM.open(sealedBox, using: key)
        guard let text = String(data: decryptedData, encoding: .utf8) else {
            throw CryptoError.decryptionFailed(NSError(domain: "CryptoHelper", code: -1, userInfo: nil))
        }
        return text
    }
    
    private func getSymmetricKey() throws -> SymmetricKey {
        guard let key = sessionKey else {
            throw CryptoError.keychainError(errSecAuthFailed)
        }
        return key
    }
    
    // MARK: - Parola Değişikliği (Atomik, yarım kalırsa kurtarılabilir)
    
    /// Yarım kalan parola değişikliğinden kurtarır. Veriler yeni parola ile şifrelenmişse pending'i ana parola yapar.
    func recoverPendingPasswordChangeIfNeeded(context: ModelContext) {
        guard let pendingPass = try? getPendingPassword() else { return }
        let pendingKey = deriveKey(from: pendingPass)
        
        let descriptor = FetchDescriptor<SifreKaydi>()
        guard let kayitlar = try? context.fetch(descriptor),
              let ilk = kayitlar.first else {
            deletePendingPassword()
            return
        }
        
        do {
            _ = try decrypt(ilk.sifreliVeri, with: pendingKey)
            try saveUserPassword(pendingPass)
            deletePendingPassword()
            setSession(fromPassword: pendingPass)
        } catch {
            deletePendingPassword()
        }
    }
    
    private func savePendingPassword(_ pass: String) throws {
        guard let data = pass.data(using: .utf8) else { throw CryptoError.invalidData }
        let deleteQ: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: pendingPasswordTag]
        SecItemDelete(deleteQ as CFDictionary)
        let addQ: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: pendingPasswordTag,
            kSecValueData as String: data,
            kSecAttrAccessible as String: keychainAccessControl
        ]
        let st = SecItemAdd(addQ as CFDictionary, nil)
        guard st == errSecSuccess else { throw CryptoError.keychainError(st) }
    }
    
    private func getPendingPassword() throws -> String {
        let q: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: pendingPasswordTag,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let st = SecItemCopyMatching(q as CFDictionary, &item)
        guard st == errSecSuccess, let data = item as? Data, let s = String(data: data, encoding: .utf8) else {
            throw CryptoError.keychainError(st)
        }
        return s
    }
    
    private func deletePendingPassword() {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrAccount as String: pendingPasswordTag]
        SecItemDelete(q as CFDictionary)
    }
    
    /// Parola değiştiğinde tüm kayıtları yeni paroladan türetilen key ile yeniden şifreler.
    /// Önce yeni parolayı geçici olarak kaydeder; kesinti olursa recoverPendingPasswordChangeIfNeeded ile kurtarılır.
    func reEncryptAllRecords(context: ModelContext, oldPassword: String, newPassword: String) throws {
        try savePendingPassword(newPassword)
        
        let oldKey = deriveKey(from: oldPassword)
        let newKey = deriveKey(from: newPassword)
        
        let descriptor = FetchDescriptor<SifreKaydi>()
        let kayitlar = try context.fetch(descriptor)
        
        for kayit in kayitlar {
            do {
                let cozulmus = try decrypt(kayit.sifreliVeri, with: oldKey)
                kayit.sifreliVeri = try encrypt(cozulmus, with: newKey)
            } catch { continue }
            
            var yeniGecmis: [String] = []
            for eski in kayit.gecmisSifreler {
                if let coz = try? decrypt(eski, with: oldKey),
                   let yeni = try? encrypt(coz, with: newKey) {
                    yeniGecmis.append(yeni)
                }
            }
            kayit.gecmisSifreler = yeniGecmis
        }
        
        try context.save()
        try saveUserPassword(newPassword)
        deletePendingPassword()
    }
    
    // MARK: - Migration (Legacy Random Key → Password-Derived)
    
    /// Eski rastgele key ile şifrelenmiş kayıtları parola türetilmiş key ile yeniden şifreler
    func runMigrationIfNeeded(context: ModelContext) throws {
        guard hasLegacyKey(), let key = sessionKey else { return }
        
        let descriptor = FetchDescriptor<SifreKaydi>()
        let kayitlar = try context.fetch(descriptor)
        
        for kayit in kayitlar {
            do {
                let cozulmus = try decryptWithLegacyKey(kayit.sifreliVeri)
                kayit.sifreliVeri = try encrypt(cozulmus, with: key)
            } catch { continue }
            
            var yeniGecmis: [String] = []
            for eski in kayit.gecmisSifreler {
                if let coz = try? decryptWithLegacyKey(eski),
                   let yeni = try? encrypt(coz, with: key) {
                    yeniGecmis.append(yeni)
                }
            }
            kayit.gecmisSifreler = yeniGecmis
        }
        
        try context.save()
        deleteLegacyKey()
    }
}
