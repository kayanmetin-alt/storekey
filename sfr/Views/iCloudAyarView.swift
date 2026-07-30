//
//  iCloudAyarView.swift
//  sfr
//
//  iCloud senkronizasyonu ayarları ve uyarılar
//

import SwiftUI
import SwiftData

struct iCloudAyarView: View {
    @Environment(\.modelContext) private var context
    @StateObject private var settings = SettingsManager.shared
    @State private var yenidenBaslatUyari = false
    @State private var iptalEdilecekDeger: Bool?
    @State private var yerelKayitBasarili = false
    @State private var yerelKayitHata = false
    @State private var kaydediliyor = false
    
    var body: some View {
        Form {
            Section {
                Toggle("iCloud'da Yedekle", isOn: $settings.iCloudSyncEnabled)
                    .onChange(of: settings.iCloudSyncEnabled) { _, yeni in
                        iptalEdilecekDeger = !yeni
                        yenidenBaslatUyari = true
                    }
            }
            
            if settings.iCloudSyncEnabled {
                Section {
                    Button {
                        yereliKaydet()
                    } label: {
                        HStack {
                            Label("Yerel Veriyi Kaydet", systemImage: "arrow.down.doc")
                            Spacer()
                            if kaydediliyor {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(kaydediliyor)
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if let tarih = settings.sonYedeklemeTarihi {
                            Text("Son yerel kayıt: \(tarihFormati(tarih))")
                                .fontWeight(.medium)
                        }
                        Text("Bu işlem veriyi bu cihaza kaydeder. iCloud senkronu açıksa CloudKit arka planda otomatik senkronize eder; ayrı bir \"iCloud'a gönderildi\" adımı yoktur.")
                    }
                }
            }
            
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Önemli Uyarılar", systemImage: "exclamationmark.triangle.fill")
                        .font(.headline)
                        .foregroundColor(.orange)
                    
                    Group {
                        uyariSatiri(
                            "Yeni cihazda verilerinize erişmek için bu cihazda kullandığınız parolanın aynısını girmeniz gerekir."
                        )
                        uyariSatiri(
                            "Parola değiştirdikten sonra iCloud senkronu tamamlanmadan cihaz değiştirirseniz, yeni cihazda eski parolanızla giriş yapmanız gerekir."
                        )
                        uyariSatiri(
                            "iCloud kapalıyken verileriniz sadece bu cihazda kalır. Cihaz kaybında verilere erişemezsiniz."
                        )
                        uyariSatiri(
                            "Değişikliğin geçerli olması için uygulamayı tamamen kapatıp yeniden açmanız gerekir."
                        )
                    }
                }
                .padding(.vertical, 8)
            }
            .listRowBackground(Color.orange.opacity(0.08))
        }
        .navigationTitle("iCloud Yedekleme")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Yeniden Başlatma Gerekli", isPresented: $yenidenBaslatUyari) {
            Button("İptal", role: .cancel) {
                if let eski = iptalEdilecekDeger {
                    settings.iCloudSyncEnabled = eski
                    iptalEdilecekDeger = nil
                }
            }
            Button("Tamam") {
                iptalEdilecekDeger = nil
            }
        } message: {
            Text("iCloud ayarının geçerli olması için uygulamayı tamamen kapatıp (uygulama değiştiriciden kaydırarak) yeniden açın. Ayar kaydedildi; uygulama şimdi kapatılmayacak.")
        }
        .alert("Yerel Kayıt Tamamlandı", isPresented: $yerelKayitBasarili) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text("Veriler bu cihaza kaydedildi. iCloud senkronu açıksa CloudKit arka planda otomatik senkronize eder.")
        }
        .alert("Kayıt Başarısız", isPresented: $yerelKayitHata) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text("Yerel kayıt yapılamadı. Lütfen tekrar deneyin.")
        }
    }
    
    private func yereliKaydet() {
        kaydediliyor = true
        do {
            try context.save()
            settings.sonYedeklemeTarihi = Date()
            kaydediliyor = false
            yerelKayitBasarili = true
        } catch {
            kaydediliyor = false
            yerelKayitHata = true
        }
    }
    
    private func tarihFormati(_ tarih: Date) -> String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        f.locale = Locale(identifier: "tr_TR")
        return f.string(from: tarih)
    }
    
    private func uyariSatiri(_ metin: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•")
                .foregroundColor(.orange)
            Text(metin)
                .font(.subheadline)
                .foregroundColor(.primary)
        }
    }
}
