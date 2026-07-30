//
//  DosyaIcerigiView.swift
//  sfr
//
//  View for folder contents - list passwords, add new, drag from outside
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

// MARK: - File Contents View
struct DosyaIcerigiView: View {
    @Bindable var dosya: SifreDosyasi
    @Environment(\.modelContext) private var context
    @StateObject private var settings = SettingsManager.shared
    var bildirimTetikle: (String) -> Void
    
    @State private var acikOlanKayitID: UUID? = nil
    @State private var duzenlenecekKayit: SifreKaydi? = nil
    @State private var ekleAcik = false
    @State private var editMode: EditMode = .inactive
    @State private var anaSayfadanEkleAcik = false
    
    private var iceridekiKayitlar: [SifreKaydi] {
        (dosya.kayitlar ?? [])
            .filter { !$0.silindiMi }
            .sorted { $0.dosyaIciSira < $1.dosyaIciSira }
    }
    
    private var disardakiKayitlar: [SifreKaydi] {
        let descriptor = FetchDescriptor<SifreKaydi>(
            predicate: #Predicate<SifreKaydi> { !$0.silindiMi && $0.dosya == nil },
            sortBy: [SortDescriptor(\.sira, order: .forward)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }
    
    var body: some View {
        List {
            Section {
                ForEach(iceridekiKayitlar) { kayit in
                    SifreSatiriView(
                        kayit: kayit,
                        acikKayitID: $acikOlanKayitID,
                        listedeGizli: settings.listedeGizli,
                        bildirimTetikle: bildirimTetikle
                    )
                    .swipeActions(edge: .leading) {
                        Button {
                            duzenlenecekKayit = kayit
                        } label: {
                            Label("Düzenle", systemImage: "pencil")
                        }
                        .tint(.orange)
                        Button(role: .destructive) {
                            kayidiDisariTasi(kayit)
                        } label: {
                            Label("Dışarı Taşı", systemImage: "arrow.up.doc")
                        }
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                        Button(role: .destructive) {
                            kayidiSil(kayit)
                        } label: {
                            Label("Sil", systemImage: "trash")
                        }
                    }
                    .onDrag {
                        NSItemProvider(object: kayit.id.uuidString as NSString)
                    }
                }
                .onMove { source, dest in
                    tasiIceride(from: source, to: dest)
                }
            } header: {
                Text("Dosya İçeriği")
            } footer: {
                Text("Ana sayfadaki şifreleri simgeye tıklayarak listeleyebilir veya yeni şifre ekleyebilirsiniz.")
            }
            
            if anaSayfadanEkleAcik && !disardakiKayitlar.isEmpty {
                Section("Ana sayfadan ekle") {
                    ForEach(disardakiKayitlar) { kayit in
                        HStack {
                            Text(kayit.grupEmoji.isEmpty ? "📄" : kayit.grupEmoji)
                                .font(.title3)
                            Text(kayit.siteAdi)
                                .font(.subheadline)
                            Spacer()
                        }
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                        .onTapGesture {
                            kayidiIceriTasi(kayit)
                        }
                        .onDrag {
                            NSItemProvider(object: kayit.id.uuidString as NSString)
                        }
                    }
                }
            }
        }
        .navigationTitle(dosya.baslik.isEmpty ? "Yeni Dosya" : dosya.baslik)
        .navigationBarTitleDisplayMode(.inline)
        .environment(\.editMode, $editMode)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                HStack {
                    Button {
                        withAnimation {
                            editMode = editMode == .active ? .inactive : .active
                        }
                    } label: {
                        Text(editMode == .active ? "Bitti" : "Sırala")
                    }
                    Button {
                        withAnimation {
                            anaSayfadanEkleAcik.toggle()
                        }
                    } label: {
                        Image(systemName: "arrow.down.doc")
                            .symbolVariant(anaSayfadanEkleAcik ? .fill : .none)
                    }
                    Button {
                        ekleAcik = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title2)
                    }
                }
            }
        }
        .sheet(isPresented: $ekleAcik) {
            YeniEkleView(hedefDosya: dosya)
        }
        .sheet(item: $duzenlenecekKayit) { kayit in
            DuzenleView(kayit: kayit)
        }
        .onDrop(of: [.text], isTargeted: nil) { providers in
            guard let provider = providers.first else { return false }
            provider.loadObject(ofClass: NSString.self) { obj, _ in
                guard let uuidStr = obj as? String, let uuid = UUID(uuidString: uuidStr) else { return }
                Task { @MainActor in
                    let descriptor = FetchDescriptor<SifreKaydi>(
                        predicate: #Predicate<SifreKaydi> { $0.dosya == nil && !$0.silindiMi }
                    )
                    let disaridaki = (try? context.fetch(descriptor)) ?? []
                    if let k = disaridaki.first(where: { $0.id == uuid }) {
                        kayidiIceriTasi(k)
                    }
                }
            }
            return true
        }
    }
    
    private func kayidiIceriTasi(_ kayit: SifreKaydi) {
        let maxSira = iceridekiKayitlar.map(\.dosyaIciSira).max() ?? -1
        kayit.dosya = dosya
        kayit.dosyaIciSira = maxSira + 1
        bildirimTetikle("Dosyaya eklendi")
    }
    
    private func kayidiSil(_ kayit: SifreKaydi) {
        kayit.silindiMi = true
        kayit.silinmeTarihi = Date()
        bildirimTetikle("Silindi")
    }
    
    private func kayidiDisariTasi(_ kayit: SifreKaydi) {
        let maxSira = (try? context.fetchCount(FetchDescriptor<SifreKaydi>())) ?? 0
        kayit.dosya = nil
        kayit.dosyaIciSira = 0
        kayit.sira = maxSira
        bildirimTetikle("Dışarı taşındı")
    }
    
    private func tasiIceride(from source: IndexSet, to dest: Int) {
        var list = iceridekiKayitlar
        guard let srcIdx = source.first, srcIdx < list.count else { return }
        let tasinan = list.remove(at: srcIdx)
        let destIdx = dest > srcIdx ? dest - 1 : dest
        list.insert(tasinan, at: min(destIdx, list.count))
        for (i, k) in list.enumerated() {
            k.dosyaIciSira = i
        }
    }
}
