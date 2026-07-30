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
    func setSession(fromPassword password: String) throws {
        sessionKey = try deriveKey(from: password)
    }
    
    /// Session key'i temizler (kilitlenme / arka plan)
    func clearSession() {
        sessionKey = nil
    }
    
    // MARK: - Key Derivation
    
    /// Paroladan PBKDF2-benzeri key türetir (aynı parola = aynı key, cihazlar arası uyum)
    func deriveKey(from password: String) throws -> SymmetricKey {
        guard let passwordData = password.data(using: .utf8),
              let saltData = KeyDerivation.salt.data(using: .utf8) else {
            throw CryptoError.invalidData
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
    
    /// Yarım kalan parola değişikliğinden kurtarır.
    /// Pending key ile tüm (boş olmayan) kayıtlar çözülürse veya kasa boşsa pending'i ana parola yapar.
    func recoverPendingPasswordChangeIfNeeded(context: ModelContext) {
        guard let pendingPass = try? getPendingPassword() else { return }
        guard let pendingKey = try? deriveKey(from: pendingPass) else {
            deletePendingPassword()
            return
        }
        
        let descriptor = FetchDescriptor<SifreKaydi>()
        guard let kayitlar = try? context.fetch(descriptor) else { return }
        
        let nonEmpty = kayitlar.filter { !$0.sifreliVeri.isEmpty }
        
        // Boş kasa veya yalnızca boş kayıtlar: pending'i güvenle yükselt
        if nonEmpty.isEmpty {
            do {
                try saveUserPassword(pendingPass)
                deletePendingPassword()
                try setSession(fromPassword: pendingPass)
            } catch {
                // Pending bırakılır; bir sonraki açılışta tekrar denenecek
            }
            return
        }
        
        do {
            for kayit in nonEmpty {
                _ = try decrypt(kayit.sifreliVeri, with: pendingKey)
            }
            try saveUserPassword(pendingPass)
            deletePendingPassword()
            try setSession(fromPassword: pendingPass)
        } catch {
            // Tümü çözülemedi → veriler hâlâ eski parolada; pending'i temizle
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
    /// Önce bellekte tüm güncellemeleri hazırlar; herhangi biri başarısız olursa commit/saveUserPassword yapılmaz.
    func reEncryptAllRecords(context: ModelContext, oldPassword: String, newPassword: String) throws {
        try savePendingPassword(newPassword)
        
        do {
            let oldKey = try deriveKey(from: oldPassword)
            let newKey = try deriveKey(from: newPassword)
            
            let descriptor = FetchDescriptor<SifreKaydi>()
            let kayitlar = try context.fetch(descriptor)
            
            var prepared: [(SifreKaydi, String, [String])] = []
            prepared.reserveCapacity(kayitlar.count)
            
            for kayit in kayitlar {
                let cozulmus = try decrypt(kayit.sifreliVeri, with: oldKey)
                let yeniSifreli = try encrypt(cozulmus, with: newKey)
                
                var yeniGecmis: [String] = []
                yeniGecmis.reserveCapacity(kayit.gecmisSifreler.count)
                for eski in kayit.gecmisSifreler {
                    let coz = try decrypt(eski, with: oldKey)
                    let yeni = try encrypt(coz, with: newKey)
                    yeniGecmis.append(yeni)
                }
                prepared.append((kayit, yeniSifreli, yeniGecmis))
            }
            
            for (kayit, yeniSifreli, yeniGecmis) in prepared {
                kayit.sifreliVeri = yeniSifreli
                kayit.gecmisSifreler = yeniGecmis
            }
            
            try context.save()
            try saveUserPassword(newPassword)
            deletePendingPassword()
        } catch let error as CryptoError {
            throw error
        } catch {
            throw CryptoError.reencryptionFailed
        }
    }
    
    // MARK: - Migration (Legacy Random Key → Password-Derived)
    
    /// Eski rastgele key ile şifrelenmiş kayıtları parola türetilmiş key ile yeniden şifreler (fail-closed).
    func runMigrationIfNeeded(context: ModelContext) throws {
        guard hasLegacyKey(), let key = sessionKey else { return }
        
        do {
            let descriptor = FetchDescriptor<SifreKaydi>()
            let kayitlar = try context.fetch(descriptor)
            
            var prepared: [(SifreKaydi, String, [String])] = []
            prepared.reserveCapacity(kayitlar.count)
            
            for kayit in kayitlar {
                let cozulmus = try decryptWithLegacyKey(kayit.sifreliVeri)
                let yeniSifreli = try encrypt(cozulmus, with: key)
                
                var yeniGecmis: [String] = []
                yeniGecmis.reserveCapacity(kayit.gecmisSifreler.count)
                for eski in kayit.gecmisSifreler {
                    let coz = try decryptWithLegacyKey(eski)
                    let yeni = try encrypt(coz, with: key)
                    yeniGecmis.append(yeni)
                }
                prepared.append((kayit, yeniSifreli, yeniGecmis))
            }
            
            for (kayit, yeniSifreli, yeniGecmis) in prepared {
                kayit.sifreliVeri = yeniSifreli
                kayit.gecmisSifreler = yeniGecmis
            }
            
            try context.save()
            deleteLegacyKey()
        } catch let error as CryptoError {
            throw error
        } catch {
            throw CryptoError.migrationFailed
        }
    }
}
