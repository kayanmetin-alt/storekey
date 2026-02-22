//
//  GeriDonusumView.swift
//  sfr
//
//  Recycle bin view - restore deleted passwords within 30 days
//

import SwiftUI
import SwiftData

// MARK: - Recycle Bin View
struct GeriDonusumView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<SifreKaydi> { $0.silindiMi == true }, sort: \SifreKaydi.silinmeTarihi, order: .reverse)
    var silinenKayitlar: [SifreKaydi]
    
    private static let geriYuklemeSuresi: TimeInterval = 30 * 24 * 60 * 60
    
    var son30GundekiKayitlar: [SifreKaydi] {
        let esik = Date().addingTimeInterval(-Self.geriYuklemeSuresi)
        return silinenKayitlar.filter { ($0.silinmeTarihi ?? .distantPast) >= esik }
    }
    
    var body: some View {
        List {
            Section {
                Text("Silinen şifreler 30 gün içinde geri yüklenebilir. Bu süre sonunda kalıcı olarak silinir.")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if son30GundekiKayitlar.isEmpty {
                ContentUnavailableView(
                    "Çöp Kutusu Boş",
                    systemImage: "trash"
                )
            } else {
                ForEach(son30GundekiKayitlar) { kayit in
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(kayit.siteAdi)
                                .font(.headline)
                            if let tarih = kayit.silinmeTarihi {
                                Text(tarih, style: .date)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        Spacer()
                        Button {
                            geriYukle(kayit)
                        } label: {
                            Label("Geri Yükle", systemImage: "arrow.uturn.backward")
                                .font(.subheadline)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }
        }
        .navigationTitle("Geri Dönüşüm Kutusu")
        .onAppear {
            kaliciSilEskiKayitlari()
        }
    }
    
    private func geriYukle(_ kayit: SifreKaydi) {
        var descriptor = FetchDescriptor<SifreKaydi>(predicate: #Predicate { !$0.silindiMi })
        descriptor.sortBy = [SortDescriptor(\.sira, order: .reverse)]
        let aktifler = (try? context.fetch(descriptor)) ?? []
        kayit.silindiMi = false
        kayit.silinmeTarihi = nil
        kayit.sira = (aktifler.first?.sira ?? -1) + 1
    }
    
    private func kaliciSilEskiKayitlari() {
        let esik = Date().addingTimeInterval(-Self.geriYuklemeSuresi)
        for kayit in silinenKayitlar where (kayit.silinmeTarihi ?? .distantPast) < esik {
            context.delete(kayit)
        }
    }
}
