//
//  Errors.swift
//  sfr
//
//  Error types for the application
//

import Foundation
import Security

// MARK: - Crypto Errors
enum CryptoError: LocalizedError {
    case invalidData
    case encryptionFailed(Error)
    case decryptionFailed(Error)
    case keychainError(OSStatus)
    case keyGenerationFailed
    case reencryptionFailed
    case migrationFailed
    case authenticationFailed
    
    var errorDescription: String? {
        switch self {
        case .invalidData:
            return NSLocalizedString("Geçersiz veri formatı", comment: "Invalid data format error")
        case .encryptionFailed(let error):
            return String(format: NSLocalizedString("Şifreleme başarısız: %@", comment: "Encryption failed"), error.localizedDescription)
        case .decryptionFailed(let error):
            return String(format: NSLocalizedString("Şifre çözme başarısız: %@", comment: "Decryption failed"), error.localizedDescription)
        case .keychainError(let status):
            return String(format: NSLocalizedString("Keychain hatası: %d", comment: "Keychain error"), status)
        case .keyGenerationFailed:
            return NSLocalizedString("Anahtar oluşturma başarısız", comment: "Key generation failed")
        case .reencryptionFailed:
            return NSLocalizedString("Yeniden şifreleme tamamlanamadı. Parola değiştirilmedi.", comment: "Re-encryption failed closed")
        case .migrationFailed:
            return NSLocalizedString("Veri migrasyonu tamamlanamadı. İşlem iptal edildi.", comment: "Migration failed closed")
        case .authenticationFailed:
            return NSLocalizedString("Kimlik doğrulama başarısız", comment: "Authentication failed")
        }
    }
}

// MARK: - Validation Errors
enum ValidationError: LocalizedError, Equatable {
    case passwordTooShort(minLength: Int)
    case passwordTooLong(maxLength: Int)
    case passwordMissingUppercase
    case passwordMissingLowercase
    case passwordMissingNumber
    case passwordMissingSpecialChar
    case passwordsDoNotMatch
    case emptyField(String)
    
    var errorDescription: String? {
        switch self {
        case .passwordTooShort(let minLength):
            return String(format: NSLocalizedString("Parola en az %d karakter olmalı", comment: "Password too short"), minLength)
        case .passwordTooLong(let maxLength):
            return String(format: NSLocalizedString("Parola en fazla %d karakter olabilir", comment: "Password too long"), maxLength)
        case .passwordMissingUppercase:
            return NSLocalizedString("En az bir büyük harf gerekli", comment: "Password missing uppercase")
        case .passwordMissingLowercase:
            return NSLocalizedString("En az bir küçük harf gerekli", comment: "Password missing lowercase")
        case .passwordMissingNumber:
            return NSLocalizedString("En az bir rakam gerekli", comment: "Password missing number")
        case .passwordMissingSpecialChar:
            return NSLocalizedString("En az bir özel karakter gerekli", comment: "Password missing special character")
        case .passwordsDoNotMatch:
            return NSLocalizedString("Parolalar eşleşmiyor", comment: "Passwords do not match")
        case .emptyField(let fieldName):
            return String(format: NSLocalizedString("%@ boş olamaz", comment: "Empty field"), fieldName)
        }
    }
}

// MARK: - Authentication Errors
enum AuthenticationError: LocalizedError {
    case invalidPassword
    case tooManyAttempts
    case lockedOut
    case biometricUnavailable
    case biometricFailed(Error?)
    
    var errorDescription: String? {
        switch self {
        case .invalidPassword:
            return NSLocalizedString("Geçersiz parola", comment: "Invalid password")
        case .tooManyAttempts:
            return NSLocalizedString("Çok fazla deneme", comment: "Too many attempts")
        case .lockedOut:
            return NSLocalizedString("Hesap kilitlendi", comment: "Account locked")
        case .biometricUnavailable:
            return NSLocalizedString("Biyometrik kimlik doğrulama kullanılamıyor", comment: "Biometric unavailable")
        case .biometricFailed(let error):
            if let error = error {
                return String(format: NSLocalizedString("Biyometrik kimlik doğrulama başarısız: %@", comment: "Biometric failed"), error.localizedDescription)
            }
            return NSLocalizedString("Biyometrik kimlik doğrulama başarısız", comment: "Biometric failed")
        }
    }
}
