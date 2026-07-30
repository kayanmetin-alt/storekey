//
//  KurtarmaView.swift
//  sfr
//
//  Password recovery view — Calm Vault slate surface
//

import SwiftUI
import SwiftData
import Combine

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
    
    /// Bumps each second so lockout remaining seconds re-render.
    @State private var tick = 0
    
    private var lockoutStatus: (locked: Bool, remainingSeconds: Int) {
        _ = tick
        return settings.isRecoveryLocked()
    }
    
    var body: some View {
        VStack(spacing: 18) {
            if lockoutStatus.locked {
                Image(systemName: "lock.slash.fill")
                    .font(.system(size: 40, weight: .medium))
                    .foregroundStyle(VaultColor.danger)
                Text("Güvenlik Kilidi")
                    .font(VaultFont.headline())
                    .foregroundStyle(VaultColor.onSlate)
                Text("\(lockoutStatus.remainingSeconds)")
                    .font(VaultFont.mono(48))
                    .foregroundStyle(VaultColor.danger)
                Text("saniye sonra tekrar deneyin")
                    .font(VaultFont.caption())
                    .foregroundStyle(VaultColor.onSlateMuted)
                Button("Geri Dön") {
                    kurtarmaModu = false
                }
                .buttonStyle(VaultPrimaryButtonStyle(filled: false))
                .padding(.horizontal, 36)
                .padding(.top, 8)
            } else {
                Text("Parola Sıfırlama")
                    .font(VaultFont.headline(24))
                    .foregroundStyle(VaultColor.onSlate)
                
                if basarili {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(VaultColor.success)
                    Text("Parolanız güncellendi.")
                        .font(VaultFont.body(15))
                        .foregroundStyle(VaultColor.onSlateMuted)
                    Button("Geri Dön") {
                        kurtarmaModu = false
                    }
                    .buttonStyle(VaultPrimaryButtonStyle())
                    .padding(.horizontal, 36)
                    .padding(.top, 8)
                } else if adim == 1 {
                    Text(settings.guvenlikSorusu)
                        .font(VaultFont.body(16))
                        .foregroundStyle(VaultColor.onSlate)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                    
                    TextField("Cevabınız", text: $girilenCevap)
                        .font(VaultFont.body(16))
                        .foregroundStyle(VaultColor.ink)
                        .vaultLockFieldChrome()
                        .padding(.horizontal, 36)
                    
                    if !mesaj.isEmpty {
                        Text(mesaj)
                            .foregroundStyle(VaultColor.danger)
                            .font(VaultFont.caption())
                            .padding(.horizontal, 36)
                    }
                    
                    HStack(spacing: 16) {
                        Button("İptal") {
                            kurtarmaModu = false
                        }
                        .foregroundStyle(VaultColor.danger)
                        .font(VaultFont.body(15))
                        
                        Spacer()
                        
                        Button("Devam Et") {
                            cevapKontrol()
                        }
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(VaultColor.onSlate)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(VaultColor.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .disabled(isLoading)
                    }
                    .padding(.horizontal, 36)
                } else if adim == 2 {
                    OzelSifreAlani(baslik: "Yeni Parola", yazi: $yeniParola, imleciGizle: false)
                        .vaultLockFieldChrome()
                        .padding(.horizontal, 36)
                    
                    OzelSifreAlani(baslik: "Tekrar", yazi: $yeniParolaTekrar, imleciGizle: false)
                        .vaultLockFieldChrome()
                        .padding(.horizontal, 36)
                    
                    if !mesaj.isEmpty {
                        Text(mesaj)
                            .foregroundStyle(VaultColor.danger)
                            .font(VaultFont.caption())
                            .padding(.horizontal, 36)
                    }
                    
                    HStack(spacing: 16) {
                        Button("İptal") {
                            kurtarmaModu = false
                        }
                        .foregroundStyle(VaultColor.danger)
                        .font(VaultFont.body(15))
                        
                        Spacer()
                        
                        Button("Kaydet") {
                            parolaSifirla()
                        }
                        .font(.system(size: 15, weight: .semibold, design: .rounded))
                        .foregroundStyle(VaultColor.onSlate)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(VaultColor.accent)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .disabled(isLoading)
                        
                        if isLoading {
                            ProgressView()
                                .tint(VaultColor.accentSoft)
                        }
                    }
                    .padding(.horizontal, 36)
                }
            }
        }
        .padding(.vertical, 8)
        .onTapGesture { hideKeyboard() }
        .onReceive(Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()) { _ in
            tick += 1
        }
    }
    
    private func cevapKontrol() {
        if CryptoHelper.shared.verifyRecoveryAnswer(girilenCevap) {
            mesaj = ""
            adim = 2
            settings.kurtarmaYanlisSayisi = 0
            settings.kurtarmaKilitBitis = 0
        } else {
            settings.incrementRecoveryAttempts()
            mesaj = "Yanlış cevap! (\(settings.kurtarmaYanlisSayisi) Hata)"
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
                // Vault key aynı kalır — yalnızca parola wrap'i yenilenir (kayıt re-encrypt yok)
                try CryptoHelper.shared.resetPasswordWithRecovery(
                    answer: girilenCevap,
                    newPassword: yeniParola
                )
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
                        mesaj = "Parola sıfırlanamadı. Lütfen tekrar deneyin."
                    }
                }
            }
        }
    }
}
