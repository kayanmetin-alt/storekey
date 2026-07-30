//
//  GirisEkrani.swift
//  sfr
//
//  Login screen with biometric authentication — Calm Vault
//

import SwiftUI
import SwiftData
import LocalAuthentication
import Combine

// MARK: - Login View
struct GirisEkrani: View {
    @Environment(\.modelContext) private var context
    @Binding var kilitAcildi: Bool
    @StateObject private var settings = SettingsManager.shared
    
    @State private var girilen = ""
    @State private var kurtarmaModu = false
    @State private var titremeSayisi: CGFloat = 0
    @State private var fieldError = false
    @State private var errorMessage = ""
    @State private var appeared = false
    
    /// Bumps each second so lockout remaining seconds re-render.
    @State private var tick = 0
    
    private var lockoutStatus: (locked: Bool, remainingSeconds: Int) {
        _ = tick
        return settings.isSystemLocked()
    }
    
    private var brandName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String
            ?? "Şifre Kasası"
    }
    
    var body: some View {
        ZStack {
            VaultAtmosphere(kind: .lock)
                .onTapGesture { hideKeyboard() }
            
            VStack(spacing: 0) {
                Spacer(minLength: 48)
                
                if !kurtarmaModu {
                    VStack(spacing: 20) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 56, weight: .medium))
                            .foregroundStyle(lockoutStatus.locked ? VaultColor.danger : VaultColor.accentSoft)
                            .scaleEffect(appeared ? 1 : 0.92)
                            .opacity(appeared ? 1 : 0)
                            .onTapGesture {
                                if !lockoutStatus.locked {
                                    faceIDDene()
                                }
                            }
                            .accessibilityLabel("Biyometrik kilit")
                        
                        Text(brandName)
                            .font(VaultFont.brand(36))
                            .foregroundStyle(VaultColor.onSlate)
                            .multilineTextAlignment(.center)
                            .offset(y: appeared ? 0 : 12)
                            .opacity(appeared ? 1 : 0)
                        
                        if lockoutStatus.locked {
                            VStack(spacing: 8) {
                                Text("Sistem Kilitlendi")
                                    .font(VaultFont.headline(22))
                                    .foregroundStyle(VaultColor.danger)
                                Text("Çok fazla hatalı deneme.")
                                    .font(VaultFont.body(15))
                                    .foregroundStyle(VaultColor.onSlateMuted)
                                Text("\(lockoutStatus.remainingSeconds) saniye bekleyin")
                                    .font(VaultFont.mono(17))
                                    .foregroundStyle(VaultColor.onSlate)
                                    .monospacedDigit()
                            }
                            .padding(.top, 8)
                        } else {
                            Text("Kasa Kilitli")
                                .font(VaultFont.headline(20))
                                .foregroundStyle(VaultColor.onSlate)
                            
                            Text("Ana parolanızla veya biyometrikle açın.")
                                .font(VaultFont.body(15))
                                .foregroundStyle(VaultColor.onSlateMuted)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                            
                            VStack(spacing: 14) {
                                ZStack {
                                    if girilen.isEmpty {
                                        Text("Parola")
                                            .foregroundStyle(VaultColor.inkMuted)
                                    } else {
                                        Text(String(repeating: "•", count: girilen.count))
                                            .foregroundStyle(VaultColor.ink)
                                    }
                                    
                                    TextField("", text: $girilen)
                                        .foregroundColor(.clear)
                                        .keyboardType(.default)
                                        .autocorrectionDisabled()
                                        .textInputAutocapitalization(.never)
                                        .multilineTextAlignment(.center)
                                        .tint(.clear)
                                        .onChange(of: girilen) { _, newValue in
                                            if newValue.count > AppConstants.maxPasswordLength {
                                                girilen = String(newValue.prefix(AppConstants.maxPasswordLength))
                                            }
                                        }
                                }
                                .font(VaultFont.mono(18))
                                .frame(height: 24)
                                .vaultLockFieldChrome(isError: fieldError)
                                .padding(.horizontal, 36)
                                .modifier(ShakeEffect(animatableData: titremeSayisi))
                                
                                if !errorMessage.isEmpty {
                                    Text(errorMessage)
                                        .foregroundStyle(VaultColor.danger)
                                        .font(VaultFont.caption())
                                        .padding(.horizontal, 36)
                                }
                                
                                Button("Giriş Yap") {
                                    girisYap()
                                }
                                .buttonStyle(VaultPrimaryButtonStyle())
                                .padding(.horizontal, 36)
                                
                                if settings.faceIdKullan {
                                    Button {
                                        faceIDDene()
                                    } label: {
                                        Label("Face ID ile Tekrar Dene", systemImage: "faceid")
                                            .font(VaultFont.body(15))
                                    }
                                    .foregroundStyle(VaultColor.accentSoft)
                                    .padding(.top, 2)
                                }
                                
                                Button("Parolamı Unuttum") {
                                    kurtarmaModu = true
                                }
                                .font(VaultFont.caption(14))
                                .foregroundStyle(VaultColor.onSlateMuted)
                                .padding(.top, 6)
                            }
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 10)
                        }
                    }
                } else {
                    KurtarmaView(kurtarmaModu: $kurtarmaModu)
                }
                
                Spacer(minLength: 40)
            }
        }
        .onAppear {
            CryptoHelper.shared.recoverPendingPasswordChangeIfNeeded(context: context)
            withAnimation(.easeOut(duration: 0.55)) {
                appeared = true
            }
            if !lockoutStatus.locked && settings.faceIdKullan {
                faceIDDene()
            }
        }
        .onReceive(Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()) { _ in
            tick += 1
        }
    }
    
    private func girisYap() {
        guard !lockoutStatus.locked else { return }
        
        guard !girilen.isEmpty else {
            errorMessage = "Parola boş olamaz"
            return
        }
        
        Task {
            do {
                try CryptoHelper.shared.unlock(withPassword: girilen, context: context)
                await MainActor.run {
                    settings.resetLockoutCounters()
                    hideKeyboard()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        kilitAcildi = true
                    }
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Yanlış parola"
                    withAnimation {
                        titremeSayisi += 1
                        fieldError = true
                    }
                    if settings.guvenlikKilidiAktif {
                        settings.incrementFailedAttempts()
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        withAnimation {
                            fieldError = false
                            girilen = ""
                            errorMessage = ""
                        }
                    }
                }
            }
        }
    }
    
    private func faceIDDene() {
        guard CryptoHelper.shared.hasCachedVaultKey() else {
            errorMessage = "Face ID için önce bir kez parolanızla giriş yapın."
            return
        }
        
        let context = LAContext()
        var error: NSError?
        
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return
        }
        
        context.evaluatePolicy(
            .deviceOwnerAuthenticationWithBiometrics,
            localizedReason: "Kasanızı açmak için biyometrik kimlik doğrulama gerekiyor"
        ) { success, authenticationError in
            DispatchQueue.main.async {
                if success {
                    do {
                        try CryptoHelper.shared.unlockWithCachedVaultKey()
                        settings.resetLockoutCounters()
                        errorMessage = ""
                        kilitAcildi = true
                    } catch {
                        errorMessage = "Face ID ile açılamadı. Parolanızla giriş yapın."
                    }
                }
            }
        }
    }
}
