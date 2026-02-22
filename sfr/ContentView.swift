//
//  ContentView.swift
//  sfr
//
//  Main content view - entry point for the app
//

import SwiftUI
import SwiftData

// MARK: - Content View
struct ContentView: View {
    @Environment(\.scenePhase) var scenePhase
    @StateObject private var settings = SettingsManager.shared
    
    @State private var kilitAcildi = false
    @State private var anaParolaVarMi = false
    @State private var kontrolYapildi = false
    @State private var arkaPlanaGirisZamani: Date?
    @State private var sonAktiviteZamani: Date?
    @State private var inactivityTimer: Timer?
    
    var body: some View {
        Group {
            if !kontrolYapildi {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle())
            } else {
                if !anaParolaVarMi {
                    KurulumEkrani(anaParolaVarMi: $anaParolaVarMi)
                } else {
                    if kilitAcildi {
                        SifreListesiView(kilitAcildi: $kilitAcildi, anaParolaVarMi: $anaParolaVarMi)
                            .onTapGesture {
                                aktiviteKaydet()
                            }
                            .gesture(
                                DragGesture()
                                    .onChanged { _ in
                                        aktiviteKaydet()
                                    }
                            )
                    } else {
                        GirisEkrani(kilitAcildi: $kilitAcildi)
                    }
                }
            }
        }
        .onAppear {
            initializeApp()
        }
        .onChange(of: scenePhase) { _, newPhase in
            handleScenePhaseChange(newPhase)
        }
        .onChange(of: kilitAcildi) { _, newValue in
            if newValue {
                aktiviteKaydet()
                baslatInactivityTimer()
            } else {
                CryptoHelper.shared.clearSession()
                durdurInactivityTimer()
            }
        }
    }
    
    // MARK: - Private Methods
    
    private func initializeApp() {
        if settings.uygulamaKuruldu {
            var parolaAlindi = false
            for _ in 0..<3 {
                if (try? CryptoHelper.shared.getUserPassword()) != nil {
                    parolaAlindi = true
                    break
                }
            }
            if parolaAlindi || CryptoHelper.shared.hasExistingAccount() {
                anaParolaVarMi = true
            } else {
                anaParolaVarMi = false
            }
            kontrolYapildi = true
            return
        }
        
        if CryptoHelper.shared.hasExistingAccount() {
            settings.uygulamaKuruldu = true
            anaParolaVarMi = true
        } else {
            CryptoHelper.shared.resetKeychain()
            anaParolaVarMi = false
        }
        kontrolYapildi = true
    }
    
    private func handleScenePhaseChange(_ newPhase: ScenePhase) {
        // Otomatik kilitleme kapalıysa hiçbir şey yapma
        guard settings.otomatikKilitAktif else { return }
        
        switch newPhase {
        case .background:
            // Arka plana geçtiğinde zamanı kaydet ve hemen kilitle
            durdurInactivityTimer()
            if kilitAcildi {
                arkaPlanaGirisZamani = Date()
                kilitAcildi = false
            }
            
        case .active:
            // Uygulama tekrar aktif olduğunda kontrol et
            if arkaPlanaGirisZamani != nil {
                // Arka plana geçmişse, geri geldiğinde mutlaka kilitle
                kilitAcildi = false
                arkaPlanaGirisZamani = nil
            } else if kilitAcildi {
                // Aktif olduğunda ve kasa açıksa timer'ı başlat
                baslatInactivityTimer()
            }
            
        case .inactive:
            // Inactive durumunda timer'ı durdur
            durdurInactivityTimer()
            if kilitAcildi {
                arkaPlanaGirisZamani = Date()
                kilitAcildi = false
            }
            
        @unknown default:
            break
        }
    }
    
    // MARK: - Inactivity Timer Methods
    
    private func aktiviteKaydet() {
        guard kilitAcildi && settings.otomatikKilitAktif else { return }
        sonAktiviteZamani = Date()
    }
    
    private func baslatInactivityTimer() {
        guard settings.otomatikKilitAktif && kilitAcildi else { return }
        
        durdurInactivityTimer()
        sonAktiviteZamani = Date()
        
        inactivityTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            kontrolInactivity()
        }
    }
    
    private func durdurInactivityTimer() {
        inactivityTimer?.invalidate()
        inactivityTimer = nil
    }
    
    private func kontrolInactivity() {
        guard settings.otomatikKilitAktif && kilitAcildi else {
            durdurInactivityTimer()
            return
        }
        
        guard let sonAktivite = sonAktiviteZamani else {
            // Aktivite kaydı yoksa kilitle
            kilitAcildi = false
            durdurInactivityTimer()
            return
        }
        
        let gecenSure = Date().timeIntervalSince(sonAktivite)
        
        // 1 dakika boyunca aktivite yoksa kilitle
        if gecenSure >= AppConstants.inactivityTimeout {
            kilitAcildi = false
            durdurInactivityTimer()
        }
    }
}
