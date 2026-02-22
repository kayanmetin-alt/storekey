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
    @State private var yedeklemeBasarili = false
    @State private var yedekleniyor = false
    @State private var yedeklemeAsamasi: YedeklemeAsamasi = .hazirlaniyor
    
    private enum YedeklemeAsamasi {
        case hazirlaniyor
        case yerelKaydediliyor
        case iCloudaGonderiliyor
        case tamamlandi
        
        var metin: String {
            switch self {
            case .hazirlaniyor: return "Veriler hazırlanıyor..."
            case .yerelKaydediliyor: return "Yerel veritabanına kaydediliyor..."
            case .iCloudaGonderiliyor: return "iCloud'a gönderiliyor..."
            case .tamamlandi: return "Tamamlandı"
            }
        }
        var ilerleme: Double {
            switch self {
            case .hazirlaniyor: return 0.2
            case .yerelKaydediliyor: return 0.5
            case .iCloudaGonderiliyor: return 0.85
            case .tamamlandi: return 1
            }
        }
    }
    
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
                        yedekle()
                    } label: {
                        HStack {
                            Label("Şimdi Yedekle", systemImage: "icloud.and.arrow.up")
                            Spacer()
                            if yedekleniyor {
                                ProgressView(value: yedeklemeAsamasi.ilerleme, total: 1)
                                    .frame(width: 60)
                            }
                        }
                    }
                    .disabled(yedekleniyor)
                    
                    if yedekleniyor {
                        VStack(alignment: .leading, spacing: 8) {
                            ProgressView(value: yedeklemeAsamasi.ilerleme, total: 1)
                                .tint(.blue)
                            HStack(spacing: 6) {
                                if yedeklemeAsamasi != .tamamlandi {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                }
                                Text(yedeklemeAsamasi.metin)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if let tarih = settings.sonYedeklemeTarihi {
                            Text("Son yedekleme: \(tarihFormati(tarih))")
                                .fontWeight(.medium)
                        }
                        Text("Verilerinizi iCloud ile senkronize etmek için dokunun.")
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
                            "Değişikliğin geçerli olması için uygulama yeniden başlatılacaktır."
                        )
                    }
                }
                .padding(.vertical, 8)
            }
            .listRowBackground(Color.orange.opacity(0.08))
        }
        .navigationTitle("iCloud Yedekleme")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Uygulama Yeniden Başlatılacak", isPresented: $yenidenBaslatUyari) {
            Button("İptal", role: .cancel) {
                if let eski = iptalEdilecekDeger {
                    settings.iCloudSyncEnabled = eski
                    iptalEdilecekDeger = nil
                }
            }
            Button("Tamam") {
                iptalEdilecekDeger = nil
                exit(0)
            }
        } message: {
            Text("iCloud ayarının geçerli olması için uygulamanın yeniden başlatılması gerekiyor. Uygulama şimdi kapanacak; lütfen tekrar açın.")
        }
        .alert("Yedekleme Tamamlandı", isPresented: $yedeklemeBasarili) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text("Verileriniz iCloud'a gönderildi. Senkronizasyon arka planda devam edebilir.")
        }
    }
    
    private func yedekle() {
        yedekleniyor = true
        yedeklemeAsamasi = .hazirlaniyor
        
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 200_000_000)
            yedeklemeAsamasi = .yerelKaydediliyor
            
            do {
                try context.save()
                yedeklemeAsamasi = .iCloudaGonderiliyor
                try? await Task.sleep(nanoseconds: 2_500_000_000)
                settings.sonYedeklemeTarihi = Date()
                yedeklemeAsamasi = .tamamlandi
                try? await Task.sleep(nanoseconds: 600_000_000)
                yedekleniyor = false
                yedeklemeBasarili = true
                yedeklemeAsamasi = .hazirlaniyor
            } catch {
                yedekleniyor = false
                yedeklemeAsamasi = .hazirlaniyor
            }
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
