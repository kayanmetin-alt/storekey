//
//  AyarlarView.swift
//  sfr
//
//  Settings view
//

import SwiftUI
import SwiftData

// MARK: - Settings View
struct AyarlarView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) var context
    @Binding var anaParolaVarMi: Bool
    @Binding var kilitAcildi: Bool
    @StateObject private var settings = SettingsManager.shared
    
    @State private var parolaDegistirmeAcik = false
    @State private var hesapSilmeAcik = false
    @State private var eskiParola = ""
    @State private var yeniParola = ""
    @State private var yeniParolaTekrar = ""
    @State private var silmeParolasi = ""
    @State private var titreme = 0.0
    @State private var renk: Color = .clear
    @State private var mesaj = ""
    @State private var isLoading = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section(header: Text("Tercihler")) {
                    Toggle("Eski Şifreleri Sakla", isOn: $settings.eskiSifreleriSakla)
                    Toggle("Listede Şifreleri Maskele", isOn: $settings.listedeGizli)
                    Toggle("Face ID ile Giriş", isOn: $settings.faceIdKullan)
                    Toggle("Güvenlik Kilidi (5 Yanlışta Kitle)", isOn: $settings.guvenlikKilidiAktif)
                    Toggle("Otomatik Kilitleme (2 Dk)", isOn: $settings.otomatikKilitAktif)
                }
                
                Section {
                    Toggle("Ana Parolamı Değiştir", isOn: $parolaDegistirmeAcik)
                }
                
                if parolaDegistirmeAcik {
                    Section(
                        header: Text("Yeni Parola Bilgileri"),
                        footer: Text("Parola değişince tüm kayıtlarınız yeni parola ile yeniden şifrelenir. Yeni cihazda bu yeni parolayı girmeniz gerekir. İşlem sırasında uygulamayı kapatmayın.")
                    ) {
                        ZStack(alignment: .leading) {
                            if eskiParola.isEmpty {
                                Text("Mevcut Parola")
                                    .foregroundColor(.gray.opacity(0.5))
                            } else {
                                Text(String(repeating: "•", count: eskiParola.count))
                                    .foregroundColor(.primary)
                            }
                            TextField("", text: $eskiParola)
                                .foregroundColor(.clear)
                                .autocorrectionDisabled()
                                .tint(.clear)
                                .onChange(of: eskiParola) { _, n in
                                    if n.count > AppConstants.maxPasswordLength {
                                        eskiParola = String(n.prefix(AppConstants.maxPasswordLength))
                                    }
                                }
                        }
                        .font(.system(size: 18, weight: .medium, design: .monospaced))
                        .frame(height: 35)
                        .modifier(ShakeEffect(animatableData: CGFloat(titreme)))
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(renk, lineWidth: 1)
                        )
                        
                        OzelSifreAlani(baslik: "Yeni Parola", yazi: $yeniParola, imleciGizle: false)
                        OzelSifreAlani(baslik: "Tekrar", yazi: $yeniParolaTekrar, imleciGizle: false)
                    }
                    
                    Section {
                        if !mesaj.isEmpty {
                            Text(mesaj)
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                        Button("Parolayı Güncelle") {
                            parolaGuncelle()
                        }
                        .bold()
                        .frame(maxWidth: .infinity)
                        .foregroundColor(.blue)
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
                
                Section(header: Text("iCloud")) {
                    NavigationLink {
                        iCloudAyarView()
                    } label: {
                        Label("Veri iCloud'da Yedekle", systemImage: "icloud")
                    }
                }
                
                Section(header: Text("Kayıt Grupları"), footer: Text("Kayıt eklerken kullanılacak emojileri seçin. Seçili emojiler şifre satırlarında görünür.")) {
                    NavigationLink {
                        EmojiSecimView()
                    } label: {
                        Label("Emoji Seçimi", systemImage: "face.smiling")
                    }
                }
                
                Section(header: Text("Geri Dönüşüm Kutusu")) {
                    NavigationLink {
                        GeriDonusumView()
                    } label: {
                        Label("Silinen Şifreler (30 gün)", systemImage: "trash")
                    }
                }
                
                Section(header: Text("Destek")) {
                    Link(destination: URL(string: "mailto:\(AppConstants.supportEmail)")!) {
                        Label("İletişim / Destek", systemImage: "envelope.fill")
                    }
                    Link(destination: URL(string: AppConstants.privacyPolicyURL)!) {
                        Label("Gizlilik Politikası", systemImage: "hand.raised.fill")
                    }
                }
                
                Section {
                    Toggle("Hesabımı ve Verileri Sil", isOn: $hesapSilmeAcik)
                        .tint(.red)
                }
                
                if hesapSilmeAcik {
                    Section(
                        header: Text("ONAY GEREKİYOR"),
                        footer: Text("Bu işlem geri alınamaz. Tüm şifreleriniz kalıcı olarak silinecektir.")
                    ) {
                        ZStack(alignment: .leading) {
                            if silmeParolasi.isEmpty {
                                Text("Onay için parolanızı girin")
                                    .foregroundColor(.gray.opacity(0.5))
                            } else {
                                Text(String(repeating: "•", count: silmeParolasi.count))
                                    .foregroundColor(.primary)
                            }
                            TextField("", text: $silmeParolasi)
                                .foregroundColor(.clear)
                                .autocorrectionDisabled()
                                .tint(.clear)
                                .onChange(of: silmeParolasi) { _, n in
                                    if n.count > AppConstants.maxPasswordLength {
                                        silmeParolasi = String(n.prefix(AppConstants.maxPasswordLength))
                                    }
                                }
                        }
                        .font(.system(size: 18, weight: .medium, design: .monospaced))
                        .frame(height: 35)
                        .modifier(ShakeEffect(animatableData: CGFloat(titreme)))
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .stroke(renk, lineWidth: 1)
                        )
                        
                        Button("HESABIMI SİL") {
                            hesabiSil()
                        }
                        .bold()
                        .frame(maxWidth: .infinity)
                        .foregroundColor(.red)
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
            }
            .navigationTitle("Ayarlar")
            .toolbar {
                Button("Bitti") {
                    dismiss()
                }
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }
    
    private func parolaGuncelle() {
        mesaj = ""
        isLoading = true
        
        Task {
            do {
                let gercek = try CryptoHelper.shared.getUserPassword()
                
                await MainActor.run {
                    if eskiParola != gercek {
                        isLoading = false
                        withAnimation {
                            titreme += 1
                            renk = .red
                            mesaj = "Mevcut parola yanlış"
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            withAnimation {
                                renk = .clear
                            }
                        }
                        return
                    }
                    
                    let validationResult = PasswordValidator.validateSetup(
                        password: yeniParola,
                        confirmation: yeniParolaTekrar
                    )
                    
                    if !validationResult.isValid {
                        isLoading = false
                        mesaj = validationResult.errorMessage ?? "Geçersiz parola"
                        return
                    }
                    
                    Task {
                        do {
                            try CryptoHelper.shared.reEncryptAllRecords(
                                context: context,
                                oldPassword: eskiParola,
                                newPassword: yeniParola
                            )
                            try CryptoHelper.shared.setSession(fromPassword: yeniParola)
                            
                            await MainActor.run {
                                mesaj = ""
                                isLoading = false
                                dismiss()
                            }
                        } catch {
                            await MainActor.run {
                                isLoading = false
                                if let cryptoError = error as? CryptoError {
                                    mesaj = cryptoError.localizedDescription
                                } else {
                                    mesaj = "Parola güncellenemedi. Lütfen tekrar deneyin."
                                }
                            }
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    mesaj = "İşlem başarısız. Lütfen tekrar deneyin."
                }
            }
        }
    }
    
    private func hesabiSil() {
        isLoading = true
        
        Task {
            do {
                let gercek = try CryptoHelper.shared.getUserPassword()
                
                await MainActor.run {
                    if silmeParolasi != gercek {
                        isLoading = false
                        withAnimation {
                            titreme += 1
                            renk = .red
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            withAnimation {
                                renk = .clear
                            }
                        }
                        return
                    }
                    
                    do {
                        try context.delete(model: SifreKaydi.self)
                        try context.delete(model: SifreAyraci.self)
                        try context.delete(model: SifreDosyasi.self)
                        settings.guvenlikSorusu = ""
                        settings.guvenlikCevabi = ""
                        settings.resetLockoutCounters()
                        settings.uygulamaKuruldu = false
                        CryptoHelper.shared.resetKeychain()
                        CryptoHelper.shared.clearSession()
                        anaParolaVarMi = false
                        kilitAcildi = false
                        isLoading = false
                        dismiss()
                    } catch {
                        isLoading = false
                        mesaj = "Veriler silinemedi. Lütfen tekrar deneyin."
                    }
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    mesaj = "Doğrulama başarısız. Lütfen tekrar deneyin."
                }
            }
        }
    }
}
