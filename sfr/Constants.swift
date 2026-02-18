//
//  Constants.swift
//  sfr
//
//  App-wide constants and configuration
//

import Foundation

// MARK: - App Constants
struct AppConstants {
    // MARK: - Password Settings
    static let minPasswordLength = 8
    static let maxPasswordLength = 64
    static let requireUppercase = true
    static let requireLowercase = true
    static let requireNumbers = true
    static let requireSpecialChars = false
    
    // MARK: - Lockout Settings
    static let autoLockTimeInterval: TimeInterval = 120  // 2 dakika (arka plan için)
    static let inactivityTimeout: TimeInterval = 60  // 1 dakika (inaktivite için)
    static let maxFailedAttempts = 5
    static let lockoutDuration: TimeInterval = 30  // 30 saniye
    
    // MARK: - Recovery Settings
    static let maxRecoveryAttempts = 3
    static let recoveryLockoutBaseDuration: TimeInterval = 30  // Her denemede artacak
    
    // MARK: - Developer / Support (Guideline 1.5.0)
    static let supportEmail = "metin_kayan@icloud.com"
    /// App Store Connect'teki Privacy Policy URL ile aynı olmalı
    static let privacyPolicyURL = "https://sites.google.com/view/storekey-privacy"
}

// MARK: - Keychain Tags
struct KeychainTags {
    static let masterKeyTag = "com.sifrekutusu.keys.master"
    static let userPassTag = "com.sifrekutusu.auth.userpass"
}

// MARK: - UserDefaults Keys
struct UserDefaultsKeys {
    static let uygulamaKuruldu = "uygulamaKuruldu"
    static let otomatikKilitAktif = "otomatikKilitAktif"
    static let guvenlikSorusu = "guvenlikSorusu"
    static let guvenlikCevabi = "guvenlikCevabi"
    static let faceIdKullan = "faceIdKullan"
    static let guvenlikKilidiAktif = "guvenlikKilidiAktif"
    static let yanlisGirisSayisi = "yanlisGirisSayisi"
    static let kilitBitisZamani = "kilitBitisZamani"
    static let kurtarmaYanlisSayisi = "kurtarmaYanlisSayisi"
    static let kurtarmaKilitBitis = "kurtarmaKilitBitis"
    static let eskiSifreleriSakla = "eskiSifreleriSakla"
    static let listedeGizli = "listedeGizli"
}
