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
    /// Foreground inactivity lock (ContentView). Background/inactive locks immediately when auto-lock is on.
    static let inactivityTimeout: TimeInterval = 60  // 1 dakika
    /// Kept aligned with inactivityTimeout for settings copy / future delayed-background use.
    static let autoLockTimeInterval: TimeInterval = inactivityTimeout
    static let maxFailedAttempts = 5
    static let lockoutDuration: TimeInterval = 30  // 30 saniye
    
    // MARK: - Clipboard
    static let clipboardExpiry: TimeInterval = 60  // kopyalanan sır ~60 sn sonra panodan düşer
    
    // MARK: - Recovery Settings
    static let maxRecoveryAttempts = 3
    static let recoveryLockoutBaseDuration: TimeInterval = 30  // Her denemede artacak
    
    // MARK: - Developer / Support (Guideline 1.5.0)
    static let supportEmail = "metin_kayan@icloud.com"
    /// App Store Connect'teki Privacy Policy URL ile aynı olmalı
    static let privacyPolicyURL = "https://sites.google.com/view/storekey-privacy"
}

// MARK: - Şifre Grupları (Emoji kategorileri)
struct SifreGrubu: Identifiable {
    let id: String
    let emoji: String
    let ad: String
    
    /// Varsayılan 18 kategori
    static let varsayilanGruplar: [SifreGrubu] = [
        SifreGrubu(id: "genel", emoji: "📄", ad: "Genel"),
        SifreGrubu(id: "email", emoji: "✉️", ad: "E-posta"),
        SifreGrubu(id: "sosyal", emoji: "👥", ad: "Sosyal Medya"),
        SifreGrubu(id: "banka", emoji: "🏦", ad: "Banka / Finans"),
        SifreGrubu(id: "kredikarti", emoji: "💳", ad: "Kredi Kartı"),
        SifreGrubu(id: "alisveris", emoji: "🛒", ad: "Alışveriş"),
        SifreGrubu(id: "streaming", emoji: "🎬", ad: "Yayın / Streaming"),
        SifreGrubu(id: "is", emoji: "💼", ad: "İş / Profesyonel"),
        SifreGrubu(id: "bulut", emoji: "☁️", ad: "Bulut Depolama"),
        SifreGrubu(id: "oyun", emoji: "🎮", ad: "Oyun"),
        SifreGrubu(id: "devlet", emoji: "🏛️", ad: "Devlet / Resmi"),
        SifreGrubu(id: "saglik", emoji: "🏥", ad: "Sağlık"),
        SifreGrubu(id: "seyahat", emoji: "✈️", ad: "Seyahat"),
        SifreGrubu(id: "wifi", emoji: "📶", ad: "Wi-Fi / Ağ"),
        SifreGrubu(id: "uygulama", emoji: "📱", ad: "Yazılım / Uygulama"),
        SifreGrubu(id: "forum", emoji: "💬", ad: "Forum / Topluluk"),
        SifreGrubu(id: "egitim", emoji: "📚", ad: "Eğitim"),
        SifreGrubu(id: "kripto", emoji: "₿", ad: "Kripto / Cüzdan")
    ]
    
    /// Ayarlarda gösterilecek tüm emojiler (kullanıcı seçer)
    static let tumEmojiler: [String] = [
        "📄", "✉️", "👥", "🏦", "💳", "🛒", "🎬", "💼", "☁️", "🎮",
        "🏛️", "🏥", "✈️", "📶", "📱", "💬", "📚", "₿", "🔐", "🏠",
        "💻", "🎵", "🎤", "📷", "🌐", "📞", "🔑", "⭐", "🌟", "🎯",
        "💡", "📌", "📋", "🏷️", "🗂️", "📂", "🔒", "🛡️", "⚙️", "🎨",
        "📺", "🎧", "📸", "🌍", "🏢", "💵", "💰", "📧", "🔔", "⏰"
    ]
    
    static let tumGruplar = varsayilanGruplar
    
    static func grup(emoji: String) -> SifreGrubu {
        varsayilanGruplar.first { $0.emoji == emoji } ?? varsayilanGruplar[0]
    }
}

// MARK: - Keychain Tags
struct KeychainTags {
    static let masterKeyTag = "com.sifrekutusu.keys.master"
    static let userPassTag = "com.sifrekutusu.auth.userpass"
    static let pendingPasswordTag = "com.sifrekutusu.auth.pending"
    /// Faz B: versioned wrap envelope (salts + wrapped vault key)
    static let vaultEnvelopeTag = "com.sifrekutusu.vault.envelope.v2"
    /// Cached vault key for biometric unlock (not the master password)
    static let vaultKeyCacheTag = "com.sifrekutusu.vault.keycache"
}

// MARK: - Key Derivation
struct KeyDerivation {
    /// Legacy v1 (pre–Faz B) — migration only
    static let legacyStaticSalt = "StoreKey.iCloud.V1"
    static let legacyIterations = 100_000
    /// Faz B PBKDF2-HMAC-SHA256
    static let pbkdf2Iterations = 210_000
    static let saltLength = 16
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
    static let seciliEmojiler = "seciliEmojiler"
    static let iCloudSyncEnabled = "iCloudSyncEnabled"
    static let sonYedeklemeTarihi = "sonYedeklemeTarihi"
}
