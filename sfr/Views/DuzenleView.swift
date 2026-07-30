//
//  DuzenleView.swift
//  sfr
//
//  Edit password entry view
//

import SwiftUI

// MARK: - Edit View
struct DuzenleView: View {
    @Environment(\.dismiss) var dismiss
    @Bindable var kayit: SifreKaydi
    @StateObject private var settings = SettingsManager.shared
    
    private var kullanilabilirEmojiler: [String] {
        !settings.seciliEmojiler.isEmpty ? settings.seciliEmojiler : SifreGrubu.varsayilanGruplar.map(\.emoji)
    }
    
    private var guncelleDisabled: Bool {
        if settings.eskiSifreleriSakla {
            return false
        }
        return pass.isEmpty
    }
    
    @State private var ad = ""
    @State private var pass = ""
    @State private var seciliGrupEmoji = "📄"
    @State private var eskiPassGosterim = ""
    @State private var gizle = true
    @State private var errorMessage = ""
    @State private var isLoading = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Bilgiler") {
                    ZStack(alignment: .leading) {
                        if ad.isEmpty {
                            Text("Site Adı")
                                .foregroundColor(.gray.opacity(0.5))
                        }
                        TextField("", text: $ad)
                            .foregroundColor(.primary)
                    }
                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                    .frame(height: 35)
                    .autocorrectionDisabled()
                    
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
                    
                    if settings.eskiSifreleriSakla {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Mevcut Şifre")
                                .font(.caption)
                                .foregroundColor(.gray)
                            HStack {
                                Text(eskiPassGosterim)
                                    .font(.monospaced(.body)())
                                    .foregroundColor(.secondary)
                                Spacer()
                                Image(systemName: "lock.circle")
                                    .foregroundColor(.gray)
                            }
                        }
                        .padding(.vertical, 5)
                        
                        HStack {
                            if gizle {
                                OzelSifreAlani(baslik: "Yeni Şifre Girin", yazi: $pass)
                            } else {
                                TextField("Yeni Şifre Girin", text: $pass)
                                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                                    .frame(height: 35)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                            }
                            Button(action: { gizle.toggle() }) {
                                Image(systemName: gizle ? "eye.slash" : "eye")
                                    .foregroundColor(.gray)
                            }
                        }
                    } else {
                        HStack {
                            if gizle {
                                OzelSifreAlani(baslik: "Şifre", yazi: $pass)
                            } else {
                                TextField("Şifre", text: $pass)
                                    .font(.system(size: 18, weight: .medium, design: .monospaced))
                                    .frame(height: 35)
                                    .autocorrectionDisabled()
                                    .textInputAutocapitalization(.never)
                            }
                            Button(action: { gizle.toggle() }) {
                                Image(systemName: gizle ? "eye.slash" : "eye")
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                    
                    if !errorMessage.isEmpty {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                    }
                }
                
                Section {
                    Button("GÜNCELLE") {
                        guncelle()
                    }
                    .disabled(ad.isEmpty || isLoading || guncelleDisabled)
                    .frame(maxWidth: .infinity)
                    
                    if isLoading {
                        HStack {
                            Spacer()
                            ProgressView()
                            Spacer()
                        }
                    }
                }
                
                if !kayit.gecmisSifreler.isEmpty {
                    Section("Şifre Geçmişi") {
                        ForEach(kayit.gecmisSifreler, id: \.self) { eskiSifreli in
                            if let cozulmus = decryptPassword(eskiSifreli) {
                                Text(cozulmus)
                                    .font(.monospaced(.caption)())
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Kaydı Düzenle")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") {
                        dismiss()
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .onAppear {
                ad = kayit.siteAdi
                let mevcutEmoji = kayit.grupEmoji.isEmpty ? "📄" : kayit.grupEmoji
                seciliGrupEmoji = kullanilabilirEmojiler.contains(mevcutEmoji) ? mevcutEmoji : (kullanilabilirEmojiler.first ?? "📄")
                if let cozulmus = decryptPassword(kayit.sifreliVeri) {
                    eskiPassGosterim = cozulmus
                    if !settings.eskiSifreleriSakla {
                        pass = cozulmus
                    }
                }
            }
        }
    }
    
    private func decryptPassword(_ encrypted: String) -> String? {
        do {
            return try CryptoHelper.shared.decrypt(encrypted)
        } catch {
            return nil
        }
    }
    
    private func guncelle() {
        guard !ad.isEmpty else {
            errorMessage = "Site adı boş olamaz"
            return
        }
        
        errorMessage = ""
        isLoading = true
        
        Task {
            do {
                let yeniSifreliVeri: String
                if !pass.isEmpty {
                    yeniSifreliVeri = try CryptoHelper.shared.encrypt(pass)
                    if settings.eskiSifreleriSakla {
                        await MainActor.run {
                            kayit.gecmisSifreler.append(kayit.sifreliVeri)
                        }
                    }
                } else {
                    yeniSifreliVeri = kayit.sifreliVeri
                }
                
                await MainActor.run {
                    kayit.siteAdi = ad
                    kayit.sifreliVeri = yeniSifreliVeri
                    kayit.grupEmoji = seciliGrupEmoji
                    kayit.tarih = Date()
                    isLoading = false
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    if let cryptoError = error as? CryptoError {
                        errorMessage = cryptoError.localizedDescription
                    } else {
                        errorMessage = "Kayıt güncellenemedi. Lütfen tekrar deneyin."
                    }
                }
            }
        }
    }
}
