//
//  YeniEkleView.swift
//  sfr
//
//  Add new password entry view
//

import SwiftUI
import SwiftData

// MARK: - Add New Entry View
struct YeniEkleView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) var context
    
    @State private var ad = ""
    @State private var pass = ""
    @State private var gizle = true
    @State private var errorMessage = ""
    @State private var isLoading = false
    
    enum Field { case name, pass }
    @FocusState private var focusedField: Field?
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ZStack(alignment: .leading) {
                        if ad.isEmpty {
                            Text("Site Adı")
                                .foregroundColor(.gray.opacity(0.5))
                        }
                        TextField("", text: $ad)
                            .foregroundColor(.primary)
                            .focused($focusedField, equals: .name)
                            .submitLabel(.next)
                            .onSubmit {
                                focusedField = .pass
                            }
                    }
                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                    .frame(height: 35)
                    .autocorrectionDisabled()
                }
                
                Section {
                    HStack {
                        ZStack(alignment: .leading) {
                            if gizle {
                                OzelSifreAlani(baslik: "Şifre", yazi: $pass, imleciGizle: false)
                                    .focused($focusedField, equals: .pass)
                            } else {
                                TextField("Şifre", text: $pass)
                                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                                    .frame(height: 35)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                                    .focused($focusedField, equals: .pass)
                            }
                        }
                        .onSubmit {
                            kaydet()
                        }
                        .submitLabel(.done)
                        
                        Button(action: {
                            gizle.toggle()
                        }) {
                            Image(systemName: gizle ? "eye.slash" : "eye")
                                .foregroundColor(.gray)
                        }
                    }
                    
                    if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                Section {
                    Button("KAYDET") {
                        kaydet()
                    }
                    .disabled(ad.isEmpty || pass.isEmpty || isLoading)
                    .frame(maxWidth: .infinity)
                    
                    if isLoading {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                    }
                }
            }
            .navigationTitle("Yeni Kayıt")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Vazgeç") {
                        dismiss()
                    }
                    .foregroundColor(.red)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    focusedField = .name
                }
            }
        }
    }
    
    private func kaydet() {
        guard !ad.isEmpty && !pass.isEmpty else {
            errorMessage = "Site adı ve şifre boş olamaz"
            return
        }
        
        errorMessage = ""
        isLoading = true
        
        Task {
            do {
                let enc = try CryptoHelper.shared.encrypt(pass)
                let mevcutSayi = try? context.fetchCount(FetchDescriptor<SifreKaydi>())
                let sira = mevcutSayi ?? 0
                
                await MainActor.run {
                    context.insert(SifreKaydi(siteAdi: ad, sifreliVeri: enc, sira: sira))
                    isLoading = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    if let cryptoError = error as? CryptoError {
                        errorMessage = cryptoError.localizedDescription
                    } else {
                        errorMessage = "Kayıt eklenemedi. Lütfen tekrar deneyin."
                    }
                }
            }
        }
    }
}
