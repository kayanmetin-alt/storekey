//
//  GirisEkrani.swift
//  sfr
//
//  Login screen with biometric authentication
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
    @State private var yaziRengi: Color = .black
    @State private var errorMessage = ""
    
    /// Bumps each second so lockout remaining seconds re-render.
    @State private var tick = 0
    
    private var lockoutStatus: (locked: Bool, remainingSeconds: Int) {
        _ = tick
        return settings.isSystemLocked()
    }
    
    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
                .onTapGesture { hideKeyboard() }
            
            VStack(spacing: 25) {
                if !kurtarmaModu {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 80))
                        .foregroundColor(lockoutStatus.locked ? .red : Color(red: 0.3, green: 0.55, blue: 0.9))
                        .onTapGesture {
                            if !lockoutStatus.locked {
                                faceIDDene()
                            }
                        }
                    
                    if lockoutStatus.locked {
                        VStack(spacing: 10) {
                            Text("Sistem Kilitlendi")
                                .font(.title)
                                .bold()
                                .foregroundColor(.red)
                            Text("Çok fazla hatalı deneme.")
                                .foregroundColor(.gray)
                            Text("\(lockoutStatus.remainingSeconds) saniye bekleyin")
                                .font(.headline)
                                .foregroundColor(.white)
                                .monospacedDigit()
                        }
                        .padding()
                        .transition(.opacity)
                    } else {
                        Text("Kasa Kilitli")
                            .font(.title)
                            .bold()
                            .foregroundColor(.white)
                        
                        ZStack {
                            if girilen.isEmpty {
                                Text("Parola")
                                    .foregroundColor(.gray)
                            } else {
                                Text(String(repeating: "•", count: girilen.count))
                                    .foregroundColor(.primary)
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
                                    // Otomatik giriş yapma - kullanıcı butona bassın
                                }
                        }
                        .font(.system(size: 18, weight: .medium, design: .monospaced))
                        .frame(height: 35)
                        .padding(10)
                        .background(Color.white)
                        .cornerRadius(10)
                        .padding(.horizontal, 40)
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(yaziRengi == .red ? Color.red : Color.clear, lineWidth: 2)
                                .padding(.horizontal, 40)
                        )
                        .modifier(ShakeEffect(animatableData: titremeSayisi))
                        
                        if !errorMessage.isEmpty {
                            Text(errorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                                .padding(.horizontal, 40)
                        }
                        
                        Button("Giriş Yap") {
                            girisYap()
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                        .padding(.horizontal, 40)
                        
                        if settings.faceIdKullan {
                            Button {
                                faceIDDene()
                            } label: {
                                Label("Face ID ile Tekrar Dene", systemImage: "faceid")
                            }
                            .foregroundColor(.blue)
                            .padding(.top, 4)
                        }
                        
                        Button("Parolamı Unuttum") {
                            kurtarmaModu = true
                        }
                        .foregroundColor(.gray)
                        .padding(.top)
                    }
                } else {
                    KurtarmaView(kurtarmaModu: $kurtarmaModu)
                }
            }
        }
        .onAppear {
            CryptoHelper.shared.recoverPendingPasswordChangeIfNeeded(context: context)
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
                        yaziRengi = .red
                    }
                    if settings.guvenlikKilidiAktif {
                        settings.incrementFailedAttempts()
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        withAnimation {
                            yaziRengi = .black
                            girilen = ""
                            errorMessage = ""
                        }
                    }
                }
            }
        }
    }
    
    private func faceIDDene() {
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
                        kilitAcildi = true
                    } catch {
                        // İlk açılışta parola ile giriş gerekir (cache yoksa)
                    }
                }
            }
        }
    }
}
