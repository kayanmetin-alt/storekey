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
    @StateObject private var settings = SettingsManager.shared
    var hedefDosya: SifreDosyasi? = nil
    
    @State private var ad = ""
    @State private var pass = ""
    @State private var seciliGrupEmoji = "📄"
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
                
                Section(header: Text("Grup")) {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(kullanilabilirEmojiler, id: \.self) { emoji in
                                Button {
                                    seciliGrupEmoji = emoji
                                } label: {
                                    Text(emoji)
                                        .font(.title2)
                                        .frame(width: 44, height: 44)
                                        .background(seciliGrupEmoji == emoji ? VaultColor.accent.opacity(0.18) : Color.gray.opacity(0.1))
                                        .clipShape(Circle())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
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
                if !kullanilabilirEmojiler.contains(seciliGrupEmoji) {
                    seciliGrupEmoji = kullanilabilirEmojiler.first ?? "📄"
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    focusedField = .name
                }
            }
        }
    }
    
    private var kullanilabilirEmojiler: [String] {
        !settings.seciliEmojiler.isEmpty ? settings.seciliEmojiler : SifreGrubu.varsayilanGruplar.map(\.emoji)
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
                let kayit: SifreKaydi
                if let dosya = hedefDosya {
                    let iceridekiler = (dosya.kayitlar ?? []).filter { !$0.silindiMi }
                    let dosyaIciSira = (iceridekiler.map(\.dosyaIciSira).max() ?? -1) + 1
                    kayit = SifreKaydi(siteAdi: ad, sifreliVeri: enc, sira: 0, grupEmoji: seciliGrupEmoji, dosya: dosya)
                    kayit.dosyaIciSira = dosyaIciSira
                } else {
                    let mevcutSayi = try? context.fetchCount(FetchDescriptor<SifreKaydi>(
                        predicate: #Predicate { $0.dosya == nil }
                    ))
                    kayit = SifreKaydi(siteAdi: ad, sifreliVeri: enc, sira: mevcutSayi ?? 0, grupEmoji: seciliGrupEmoji)
                }
                await MainActor.run {
                    context.insert(kayit)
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
