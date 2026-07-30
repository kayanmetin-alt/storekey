//
//  KurulumEkrani.swift
//  sfr
//
//  Setup screen for initial password creation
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
    
    enum Field { case pass1, pass2, question, answer }
    @FocusState private var focusedField: Field?
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "lock.shield.fill")
                            .font(.system(size: 44))
                            .foregroundStyle(.blue.opacity(0.8))
                        Text("Kasanızı Oluşturun")
                            .font(.title2)
                            .fontWeight(.bold)
                            .multilineTextAlignment(.center)
                        Text("Güçlü bir ana parola belirleyin.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                    .listRowSeparator(.hidden)
                }
                
                Section(
                    header: Text("Ana Parola"),
                    footer: Text("Bu parola verilerinizi şifreler. Yeni cihazda aynı parolayı girerek iCloud yedeklerinize erişebilirsiniz.")
                ) {
                    HStack {
                        ZStack(alignment: .leading) {
                            if gizle1 {
                                OzelSifreAlani(baslik: "Parola", yazi: $yeniParola)
                                    .focused($focusedField, equals: .pass1)
                            } else {
                                TextField("Parola", text: $yeniParola)
                                    .font(.system(size: 18, weight: .medium, design: .monospaced))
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
                                .foregroundColor(.gray)
                        }
                    }
                    HStack {
                        ZStack(alignment: .leading) {
                            if gizle2 {
                                OzelSifreAlani(baslik: "Tekrar", yazi: $yeniParolaTekrar)
                                    .focused($focusedField, equals: .pass2)
                            } else {
                                TextField("Tekrar", text: $yeniParolaTekrar)
                                    .font(.system(size: 18, weight: .medium, design: .monospaced))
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
                                .foregroundColor(.gray)
                        }
                    }
                }
                
                Section(
                    header: Text("Kurtarma Bilgileri"),
                    footer: Text("Yeni bir cihaza geçtiğinizde, iCloud'daki verilerinizi indirebilmek için bu parolanın aynısını girmeniz gerekir.")
                ) {
                    TextField("Güvenlik Sorusu", text: $soru)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .question)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .answer }
                    TextField("Cevabı", text: $cevap)
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .answer)
                        .submitLabel(.done)
                        .onSubmit { hideKeyboard() }
                }
                
                Section {
                    if !hata.isEmpty {
                        Text(hata)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                    Button("Kasanı Oluştur") {
                        kurulumuTamamla()
                    }
                    .bold()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.blue)
                    .foregroundColor(.white)
                    .disabled(isLoading)
                    if isLoading {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Kurulum")
            .scrollDismissesKeyboard(.interactively)
        }
    }
    
    private func kurulumuTamamla() {
        hata = ""
        
        // Validation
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
                try CryptoHelper.shared.saveUserPassword(yeniParola)
                try CryptoHelper.shared.setSession(fromPassword: yeniParola)
                settings.guvenlikSorusu = soru
                settings.guvenlikCevabi = cevap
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
