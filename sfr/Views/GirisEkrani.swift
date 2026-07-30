//
//  GirisEkrani.swift
//  sfr
//
//  Login screen with biometric authentication
//

import SwiftUI
import SwiftData
import LocalAuthentication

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
    
    @State private var timer: Timer?
    
    private var lockoutStatus: (locked: Bool, remainingSeconds: Int) {
        settings.isSystemLocked()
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
            startTimer()
        }
        .onDisappear {
            stopTimer()
        }
    }
    
    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            // Timer sadece lockout kontrolü için
            _ = settings.isSystemLocked()
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func girisYap() {
        guard !lockoutStatus.locked else { return }
        
        guard !girilen.isEmpty else {
            errorMessage = "Parola boş olamaz"
            return
        }
        
        Task {
            do {
                let gercek = try CryptoHelper.shared.getUserPassword()
                
                await MainActor.run {
                    if girilen == gercek {
                        do {
                            settings.resetLockoutCounters()
                            try CryptoHelper.shared.setSession(fromPassword: girilen)
                            hideKeyboard()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                                kilitAcildi = true
                            }
                        } catch {
                            errorMessage = "Oturum açılamadı. Lütfen tekrar deneyin."
                        }
                    } else {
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
            } catch {
                await MainActor.run {
                    errorMessage = "Giriş yapılamadı. Lütfen tekrar deneyin."
                    withAnimation {
                        titremeSayisi += 1
                        yaziRengi = .red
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
                        let pass = try CryptoHelper.shared.getUserPassword()
                        settings.resetLockoutCounters()
                        try CryptoHelper.shared.setSession(fromPassword: pass)
                        kilitAcildi = true
                    } catch {
                        // Parola/oturum açılamazsa Face ID ile açılamaz
                    }
                }
            }
        }
    }
}
