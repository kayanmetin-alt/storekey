//
//  KurulumEkrani.swift
//  sfr
//
//  Setup screen for initial password creation — Calm Vault
//

import SwiftUI

// MARK: - Setup View
struct KurulumEkrani: View {
    @Binding var anaParolaVarMi: Bool
    @StateObject private var settings = SettingsManager.shared
    
    @State private var yeniParola = ""
    @State private var yeniParolaTekrar = ""
    @State private var soru = ""
    @State private var cevap = ""
    @State private var hata = ""
    @State private var gizle1 = true
    @State private var gizle2 = true
    @State private var isLoading = false
    @State private var appeared = false
    
    enum Field { case pass1, pass2, question, answer }
    @FocusState private var focusedField: Field?
    
    private var brandName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String
            ?? "Şifre Kasası"
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                VaultAtmosphere(kind: .vault)
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 28) {
                        VStack(spacing: 12) {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 44, weight: .medium))
                                .foregroundStyle(VaultColor.accent)
                                .scaleEffect(appeared ? 1 : 0.94)
                                .opacity(appeared ? 1 : 0)
                            
                            Text(brandName)
                                .font(VaultFont.brand(34))
                                .foregroundStyle(VaultColor.ink)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                            
                            Text("Kasanızı Oluşturun")
                                .font(VaultFont.headline(22))
                                .foregroundStyle(VaultColor.ink)
                                .frame(maxWidth: .infinity)
                            
                            Text("Güçlü bir ana parola belirleyin.")
                                .font(VaultFont.body(15))
                                .foregroundStyle(VaultColor.inkMuted)
                                .multilineTextAlignment(.center)
                                .frame(maxWidth: .infinity)
                        }
                        .padding(.top, 12)
                        
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Ana Parola")
                                .font(VaultFont.caption(13))
                                .foregroundStyle(VaultColor.inkMuted)
                            
                            HStack {
                                ZStack(alignment: .leading) {
                                    if gizle1 {
                                        OzelSifreAlani(baslik: "Parola", yazi: $yeniParola)
                                            .focused($focusedField, equals: .pass1)
                                    } else {
                                        TextField("Parola", text: $yeniParola)
                                            .font(VaultFont.mono(18))
                                            .frame(height: 35)
                                            .autocorrectionDisabled()
                                            .textInputAutocapitalization(.never)
                                            .focused($focusedField, equals: .pass1)
                                            .onChange(of: yeniParola) { _, n in
                                                if n.count > AppConstants.maxPasswordLength {
                                                    yeniParola = String(n.prefix(AppConstants.maxPasswordLength))
                                                }
                                            }
                                    }
                                }
                                .onSubmit { focusedField = .pass2 }
                                Button(action: { gizle1.toggle() }) {
                                    Image(systemName: gizle1 ? "eye.slash" : "eye")
                                        .foregroundStyle(VaultColor.inkMuted)
                                }
                            }
                            .vaultLockFieldChrome()
                            
                            HStack {
                                ZStack(alignment: .leading) {
                                    if gizle2 {
                                        OzelSifreAlani(baslik: "Tekrar", yazi: $yeniParolaTekrar)
                                            .focused($focusedField, equals: .pass2)
                                    } else {
                                        TextField("Tekrar", text: $yeniParolaTekrar)
                                            .font(VaultFont.mono(18))
                                            .frame(height: 35)
                                            .autocorrectionDisabled()
                                            .textInputAutocapitalization(.never)
                                            .focused($focusedField, equals: .pass2)
                                            .onChange(of: yeniParolaTekrar) { _, n in
                                                if n.count > AppConstants.maxPasswordLength {
                                                    yeniParolaTekrar = String(n.prefix(AppConstants.maxPasswordLength))
                                                }
                                            }
                                    }
                                }
                                .onSubmit { focusedField = .question }
                                Button(action: { gizle2.toggle() }) {
                                    Image(systemName: gizle2 ? "eye.slash" : "eye")
                                        .foregroundStyle(VaultColor.inkMuted)
                                }
                            }
                            .vaultLockFieldChrome()
                            
                            Text("Bu parola verilerinizi şifreler.")
                                .font(VaultFont.caption(12))
                                .foregroundStyle(VaultColor.inkMuted)
                        }
                        
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Kurtarma Bilgileri")
                                .font(VaultFont.caption(13))
                                .foregroundStyle(VaultColor.inkMuted)
                            
                            TextField("Güvenlik Sorusu", text: $soru)
                                .font(VaultFont.body(16))
                                .autocorrectionDisabled()
                                .focused($focusedField, equals: .question)
                                .submitLabel(.next)
                                .onSubmit { focusedField = .answer }
                                .vaultLockFieldChrome()
                            
                            TextField("Cevabı", text: $cevap)
                                .font(VaultFont.body(16))
                                .autocorrectionDisabled()
                                .focused($focusedField, equals: .answer)
                                .submitLabel(.done)
                                .onSubmit { hideKeyboard() }
                                .vaultLockFieldChrome()
                        }
                        
                        if !hata.isEmpty {
                            Text(hata)
                                .foregroundStyle(VaultColor.danger)
                                .font(VaultFont.caption())
                        }
                        
                        Button {
                            kurulumuTamamla()
                        } label: {
                            if isLoading {
                                ProgressView()
                                    .tint(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                            } else {
                                Text("Kasanı Oluştur")
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(VaultPrimaryButtonStyle())
                        .disabled(isLoading)
                        .padding(.bottom, 32)
                    }
                    .padding(.horizontal, 24)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 8)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Kurulum")
                        .font(VaultFont.caption(14))
                        .foregroundStyle(VaultColor.inkMuted)
                }
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                appeared = true
            }
        }
    }
    
    private func kurulumuTamamla() {
        hata = ""
        
        let validationResult = PasswordValidator.validateSetup(
            password: yeniParola,
            confirmation: yeniParolaTekrar
        )
        
        if !validationResult.isValid {
            hata = validationResult.errorMessage ?? "Geçersiz parola"
            return
        }
        
        if soru.isEmpty || cevap.isEmpty {
            hata = "Güvenlik sorusu gerekli."
            return
        }
        
        isLoading = true
        
        Task {
            do {
                try CryptoHelper.shared.createVault(password: yeniParola, recoveryAnswer: cevap)
                settings.guvenlikSorusu = soru
                settings.clearRecoveryAnswerLocalOnly()
                settings.uygulamaKuruldu = true
                
                await MainActor.run {
                    anaParolaVarMi = true
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    if let cryptoError = error as? CryptoError {
                        hata = cryptoError.localizedDescription
                    } else {
                        hata = "Parola kaydedilemedi. Lütfen tekrar deneyin."
                    }
                }
            }
        }
    }
}
