//
//  KurtarmaView.swift
//  sfr
//
//  Password recovery view
//

import SwiftUI
import SwiftData

// MARK: - Recovery View
struct KurtarmaView: View {
    @Environment(\.modelContext) private var modelContext
    @Binding var kurtarmaModu: Bool
    @StateObject private var settings = SettingsManager.shared
    
    @State private var girilenCevap = ""
    @State private var yeniParola = ""
    @State private var yeniParolaTekrar = ""
    @State private var mesaj = ""
    @State private var adim = 1
    @State private var basarili = false
    @State private var isLoading = false
    
    @State private var timer: Timer?
    
    private var lockoutStatus: (locked: Bool, remainingSeconds: Int) {
        settings.isRecoveryLocked()
    }
    
    var body: some View {
        VStack(spacing: 20) {
            if lockoutStatus.locked {
                Image(systemName: "lock.slash.fill")
                    .font(.largeTitle)
                    .foregroundColor(.red)
                Text("Güvenlik Kilidi")
                    .font(.headline)
                    .foregroundColor(.white)
                Text("\(lockoutStatus.remainingSeconds)")
                    .font(.system(size: 50, weight: .bold, design: .monospaced))
                    .foregroundColor(.red)
                Text("saniye sonra tekrar deneyin")
                    .font(.caption)
                    .foregroundColor(.gray)
                Button("Geri Dön") {
                    kurtarmaModu = false
                }
                .padding()
                .background(Color.white)
                .cornerRadius(10)
                .padding(.top)
            } else {
                Text("Parola Sıfırlama")
                    .font(.title2)
                    .bold()
                    .foregroundColor(.white)
                
                if basarili {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.largeTitle)
                        .foregroundColor(.green)
                    Button("Geri Dön") {
                        kurtarmaModu = false
                    }
                    .padding()
                    .background(Color.white)
                    .cornerRadius(10)
                } else if adim == 1 {
                    Text(settings.guvenlikSorusu)
                        .font(.headline)
                        .foregroundColor(.white)
                        .padding(.horizontal)
                    
                    TextField("Cevabınız", text: $girilenCevap)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(10)
                        .padding(.horizontal)
                    
                    if !mesaj.isEmpty {
                        Text(mesaj)
                            .foregroundColor(.yellow)
                            .font(.caption)
                            .padding(.horizontal)
                    }
                    
                    HStack {
                        Button("İptal") {
                            kurtarmaModu = false
                        }
                        .foregroundColor(.red)
                        Spacer()
                        Button("Devam Et") {
                            cevapKontrol()
                        }
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                        .disabled(isLoading)
                    }
                    .padding(.horizontal, 40)
                } else if adim == 2 {
                    OzelSifreAlani(baslik: "Yeni Parola", yazi: $yeniParola, imleciGizle: false)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(10)
                        .padding(.horizontal)
                    
                    OzelSifreAlani(baslik: "Tekrar", yazi: $yeniParolaTekrar, imleciGizle: false)
                        .padding()
                        .background(Color.white)
                        .cornerRadius(10)
                        .padding(.horizontal)
                    
                    if !mesaj.isEmpty {
                        Text(mesaj)
                            .foregroundColor(.red)
                            .font(.caption)
                            .padding(.horizontal)
                    }
                    
                    HStack {
                        Button("İptal") {
                            kurtarmaModu = false
                        }
                        .foregroundColor(.red)
                        Spacer()
                        Button("Kaydet") {
                            parolaSifirla()
                        }
                        .padding()
                        .background(Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                        .disabled(isLoading)
                        if isLoading {
                            ProgressView()
                                .padding(.leading, 8)
                        }
                    }
                    .padding(.horizontal, 40)
                }
            }
        }
        .padding()
        .background(Color.gray.opacity(0.2))
        .cornerRadius(20)
        .padding()
        .onTapGesture { hideKeyboard() }
        .onAppear {
            startTimer()
        }
        .onDisappear {
            stopTimer()
        }
    }
    
    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            _ = settings.isRecoveryLocked()
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func cevapKontrol() {
        let dogruCevap = settings.guvenlikCevabi
        
        // Case-sensitive karşılaştırma (güvenlik için)
        if girilenCevap == dogruCevap {
            mesaj = ""
            adim = 2
            settings.kurtarmaYanlisSayisi = 0
            settings.kurtarmaKilitBitis = 0
        } else {
            settings.incrementRecoveryAttempts()
            mesaj = "Yanlış cevap! (\(settings.kurtarmaYanlisSayisi) Hata)"
            
            if settings.kurtarmaYanlisSayisi >= AppConstants.maxRecoveryAttempts {
                // Lockout otomatik ayarlandı
            }
        }
    }
    
    private func parolaSifirla() {
        mesaj = ""
        
        let validationResult = PasswordValidator.validateSetup(
            password: yeniParola,
            confirmation: yeniParolaTekrar
        )
        
        if !validationResult.isValid {
            mesaj = validationResult.errorMessage ?? "Geçersiz parola"
            return
        }
        
        isLoading = true
        
        Task {
            do {
                // Eski parolayı okumadan yenisini yazma — kayıtlar önce yeniden şifrelenmeli
                let eskiParola = try CryptoHelper.shared.getUserPassword()
                try CryptoHelper.shared.reEncryptAllRecords(
                    context: modelContext,
                    oldPassword: eskiParola,
                    newPassword: yeniParola
                )
                try CryptoHelper.shared.setSession(fromPassword: yeniParola)
                settings.kurtarmaYanlisSayisi = 0
                settings.kurtarmaKilitBitis = 0
                
                await MainActor.run {
                    basarili = true
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    if let cryptoError = error as? CryptoError {
                        mesaj = cryptoError.localizedDescription
                    } else {
                        mesaj = "Kayıtlar yeniden şifrelenemedi; yeni parola kaydedilmedi. Lütfen tekrar deneyin."
                    }
                }
            }
        }
    }
}
