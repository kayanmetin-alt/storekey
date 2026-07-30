//
//  SettingsManager.swift
//  sfr
//
//  Centralized settings management
//

import Foundation
import SwiftUI
import Combine

// MARK: - Settings Manager
class SettingsManager: ObservableObject {
    static let shared = SettingsManager()
    
    private let userDefaults: UserDefaults
    private var isLoadingSettings = false
    
    /// Production uses `.standard`. Tests may inject a disposable suite.
    init(userDefaults: UserDefaults = .standard) {
        self.userDefaults = userDefaults
        loadSettings()
    }
    
    private func loadSettings() {
        isLoadingSettings = true
        defer { isLoadingSettings = false }
        
        uygulamaKuruldu = userDefaults.bool(forKey: UserDefaultsKeys.uygulamaKuruldu)
        faceIdKullan = userDefaults.bool(forKey: UserDefaultsKeys.faceIdKullan)
        guvenlikKilidiAktif = userDefaults.object(forKey: UserDefaultsKeys.guvenlikKilidiAktif) as? Bool ?? true
        otomatikKilitAktif = userDefaults.bool(forKey: UserDefaultsKeys.otomatikKilitAktif)
        yanlisGirisSayisi = userDefaults.integer(forKey: UserDefaultsKeys.yanlisGirisSayisi)
        kilitBitisZamani = userDefaults.double(forKey: UserDefaultsKeys.kilitBitisZamani)
        guvenlikSorusu = userDefaults.string(forKey: UserDefaultsKeys.guvenlikSorusu) ?? ""
        guvenlikCevabi = userDefaults.string(forKey: UserDefaultsKeys.guvenlikCevabi) ?? ""
        kurtarmaYanlisSayisi = userDefaults.integer(forKey: UserDefaultsKeys.kurtarmaYanlisSayisi)
        kurtarmaKilitBitis = userDefaults.double(forKey: UserDefaultsKeys.kurtarmaKilitBitis)
        eskiSifreleriSakla = userDefaults.bool(forKey: UserDefaultsKeys.eskiSifreleriSakla)
        listedeGizli = userDefaults.bool(forKey: UserDefaultsKeys.listedeGizli)
        seciliEmojiler = (userDefaults.array(forKey: UserDefaultsKeys.seciliEmojiler) as? [String]) ?? SifreGrubu.varsayilanGruplar.map(\.emoji)
        iCloudSyncEnabled = userDefaults.object(forKey: UserDefaultsKeys.iCloudSyncEnabled) as? Bool ?? false
        sonYedeklemeTarihi = userDefaults.object(forKey: UserDefaultsKeys.sonYedeklemeTarihi) as? Date
    }
    
    // MARK: - Setup
    @Published var uygulamaKuruldu = false {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(uygulamaKuruldu, forKey: UserDefaultsKeys.uygulamaKuruldu)
        }
    }
    
    // MARK: - Security Settings
    @Published var faceIdKullan = true {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(faceIdKullan, forKey: UserDefaultsKeys.faceIdKullan)
        }
    }
    @Published var guvenlikKilidiAktif = true {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(guvenlikKilidiAktif, forKey: UserDefaultsKeys.guvenlikKilidiAktif)
        }
    }
    @Published var otomatikKilitAktif = true {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(otomatikKilitAktif, forKey: UserDefaultsKeys.otomatikKilitAktif)
        }
    }
    
    // MARK: - Lockout Settings
    @Published var yanlisGirisSayisi = 0 {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(yanlisGirisSayisi, forKey: UserDefaultsKeys.yanlisGirisSayisi)
        }
    }
    @Published var kilitBitisZamani: Double = 0 {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(kilitBitisZamani, forKey: UserDefaultsKeys.kilitBitisZamani)
        }
    }
    
    // MARK: - Recovery Settings
    @Published var guvenlikSorusu: String = "" {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(guvenlikSorusu, forKey: UserDefaultsKeys.guvenlikSorusu)
        }
    }
    /// Legacy-only field during migration. Faz B stores recovery wrap in Keychain — do not persist new answers here.
    @Published var guvenlikCevabi: String = "" {
        didSet {
            guard !isLoadingSettings else { return }
            // Intentionally not writing recovery answers to UserDefaults anymore.
        }
    }

    /// Clears in-memory legacy answer after Keychain migration (no UserDefaults write).
    func clearRecoveryAnswerLocalOnly() {
        isLoadingSettings = true
        guvenlikCevabi = ""
        isLoadingSettings = false
        userDefaults.removeObject(forKey: UserDefaultsKeys.guvenlikCevabi)
    }
    @Published var kurtarmaYanlisSayisi = 0 {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(kurtarmaYanlisSayisi, forKey: UserDefaultsKeys.kurtarmaYanlisSayisi)
        }
    }
    @Published var kurtarmaKilitBitis: Double = 0 {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(kurtarmaKilitBitis, forKey: UserDefaultsKeys.kurtarmaKilitBitis)
        }
    }
    
    // MARK: - Display Settings
    @Published var eskiSifreleriSakla = false {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(eskiSifreleriSakla, forKey: UserDefaultsKeys.eskiSifreleriSakla)
        }
    }
    @Published var listedeGizli = true {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(listedeGizli, forKey: UserDefaultsKeys.listedeGizli)
        }
    }
    
    @Published var seciliEmojiler: [String] = SifreGrubu.varsayilanGruplar.map(\.emoji) {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(seciliEmojiler, forKey: UserDefaultsKeys.seciliEmojiler)
        }
    }
    
    // MARK: - iCloud Sync
    @Published var iCloudSyncEnabled: Bool = false {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(iCloudSyncEnabled, forKey: UserDefaultsKeys.iCloudSyncEnabled)
        }
    }
    @Published var sonYedeklemeTarihi: Date? = nil {
        didSet {
            guard !isLoadingSettings else { return }
            userDefaults.set(sonYedeklemeTarihi, forKey: UserDefaultsKeys.sonYedeklemeTarihi)
        }
    }
    
    // MARK: - Helper Methods
    func resetLockoutCounters() {
        yanlisGirisSayisi = 0
        kurtarmaYanlisSayisi = 0
        kilitBitisZamani = 0
        kurtarmaKilitBitis = 0
    }
    
    func incrementFailedAttempts() {
        yanlisGirisSayisi += 1
        if yanlisGirisSayisi >= AppConstants.maxFailedAttempts {
            kilitBitisZamani = Date().timeIntervalSince1970 + AppConstants.lockoutDuration
        }
    }
    
    func incrementRecoveryAttempts() {
        kurtarmaYanlisSayisi += 1
        let cezaSuresi = Double((kurtarmaYanlisSayisi - 2) * Int(AppConstants.recoveryLockoutBaseDuration))
        if cezaSuresi > 0 {
            kurtarmaKilitBitis = Date().timeIntervalSince1970 + cezaSuresi
        }
    }
    
    func isSystemLocked() -> (locked: Bool, remainingSeconds: Int) {
        guard guvenlikKilidiAktif else {
            return (false, 0)
        }
        
        let now = Date().timeIntervalSince1970
        if now < kilitBitisZamani {
            return (true, Int(kilitBitisZamani - now))
        } else {
            if yanlisGirisSayisi > 0 {
                yanlisGirisSayisi = 0
            }
            return (false, 0)
        }
    }
    
    func isRecoveryLocked() -> (locked: Bool, remainingSeconds: Int) {
        let now = Date().timeIntervalSince1970
        if kurtarmaKilitBitis == 0 || now >= kurtarmaKilitBitis {
            return (false, 0)
        } else {
            return (true, Int(kurtarmaKilitBitis - now))
        }
    }
}
