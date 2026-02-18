//
//  CryptoHelper.swift
//  sfr
//
//  Cryptographic operations and keychain management
//

import Foundation
import CryptoKit
import Security

// MARK: - Crypto Helper
class CryptoHelper {
    static let shared = CryptoHelper()
    
    private init() {}
    
    // MARK: - Private Properties
    private let masterKeyTag = KeychainTags.masterKeyTag
    private let userPassTag = KeychainTags.userPassTag
    
    // MARK: - Keychain Access Control
    // Veriler sadece aygıt açıkken ve bu aygıt üzerinde erişilebilir
    private let keychainAccessControl = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    
    // MARK: - Keychain Operations
    
    /// Keychain'i sıfırlar (tüm verileri siler)
    func resetKeychain() {
        let deleteQuery1: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: userPassTag
        ]
        SecItemDelete(deleteQuery1 as CFDictionary)
        
        let deleteQuery2: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: masterKeyTag
        ]
        SecItemDelete(deleteQuery2 as CFDictionary)
    }
    
    /// Kullanıcı parolasını Keychain'e kaydeder
    /// - Parameter pass: Kaydedilecek parola
    /// - Throws: CryptoError if operation fails
    func saveUserPassword(_ pass: String) throws {
        guard let data = pass.data(using: .utf8) else {
            throw CryptoError.invalidData
        }
        
        // Mevcut öğeyi sil
        let deleteQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: userPassTag
        ]
        SecItemDelete(deleteQuery as CFDictionary)
        
        // Yeni öğeyi ekle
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
    
    /// Keychain'den kullanıcı parolasını alır
    /// - Returns: Kullanıcı parolası
    /// - Throws: CryptoError if operation fails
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
    
    // MARK: - Encryption/Decryption
    
    /// Metni şifreler
    /// - Parameter text: Şifrelenecek metin
    /// - Returns: Base64 kodlanmış şifreli metin
    /// - Throws: CryptoError if operation fails
    func encrypt(_ text: String) throws -> String {
        guard let data = text.data(using: .utf8) else {
            throw CryptoError.invalidData
        }
        
        let key = try getSymmetricKey()
        
        do {
            let sealedBox = try AES.GCM.seal(data, using: key)
            guard let combined = sealedBox.combined else {
                throw CryptoError.encryptionFailed(NSError(domain: "CryptoHelper", code: -1, userInfo: [NSLocalizedDescriptionKey: "Sealed box combined data is nil"]))
            }
            return combined.base64EncodedString()
        } catch {
            throw CryptoError.encryptionFailed(error)
        }
    }
    
    /// Şifreli metni çözer
    /// - Parameter base64String: Base64 kodlanmış şifreli metin
    /// - Returns: Çözülmüş metin
    /// - Throws: CryptoError if operation fails
    func decrypt(_ base64String: String) throws -> String {
        guard let data = Data(base64Encoded: base64String) else {
            throw CryptoError.invalidData
        }
        
        let key = try getSymmetricKey()
        
        do {
            let sealedBox = try AES.GCM.SealedBox(combined: data)
            let decryptedData = try AES.GCM.open(sealedBox, using: key)
            guard let text = String(data: decryptedData, encoding: .utf8) else {
                throw CryptoError.decryptionFailed(NSError(domain: "CryptoHelper", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to convert decrypted data to string"]))
            }
            return text
        } catch {
            throw CryptoError.decryptionFailed(error)
        }
    }
    
    // MARK: - Private Methods
    
    /// Symmetric key'i alır veya oluşturur
    /// - Returns: AES-GCM için symmetric key
    /// - Throws: CryptoError if operation fails
    private func getSymmetricKey() throws -> SymmetricKey {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrAccount as String: masterKeyTag,
            kSecReturnData as String: true
        ]
        
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        
        if status == errSecSuccess, let data = item as? Data {
            return SymmetricKey(data: data)
        } else {
            // Yeni key oluştur
            let newKey = SymmetricKey(size: .bits256)
            let keyData = newKey.withUnsafeBytes { Data($0) }
            
            let addQuery: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrAccount as String: masterKeyTag,
                kSecValueData as String: keyData,
                kSecAttrAccessible as String: keychainAccessControl
            ]
            
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw CryptoError.keychainError(addStatus)
            }
            
            return newKey
        }
    }
}
