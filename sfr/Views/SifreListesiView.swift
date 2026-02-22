//
//  SifreListesiView.swift
//  sfr
//
//  Password list view with search and management
//

import SwiftUI
import SwiftData

// MARK: - List Item (Kayıt veya Ayraç)
enum ListeOgesi: Identifiable {
    case kayit(SifreKaydi)
    case ayrac(SifreAyraci)
    
    var id: UUID {
        switch self {
        case .kayit(let k): return k.id
        case .ayrac(let a): return a.id
        }
    }
    
    var sira: Int {
        switch self {
        case .kayit(let k): return k.sira
        case .ayrac(let a): return a.sira
        }
    }
}

// MARK: - Password List View
struct SifreListesiView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<SifreKaydi> { !$0.silindiMi }, sort: \SifreKaydi.sira, order: .forward) var kayitlar: [SifreKaydi]
    @Query(sort: \SifreAyraci.sira, order: .forward) var ayraclar: [SifreAyraci]
    @Binding var kilitAcildi: Bool
    @Binding var anaParolaVarMi: Bool
    @StateObject private var settings = SettingsManager.shared
    
    @State private var ekleAcik = false
    @State private var ayarlarAcik = false
    @State private var ayracEkleAcik = false
    @State private var acikOlanKayitID: UUID? = nil
    @State private var bildirimGoster = false
    @State private var duzenlenecekKayit: SifreKaydi? = nil
    @State private var duzenlenecekAyrac: SifreAyraci? = nil
    @State private var editMode: EditMode = .inactive
    @State private var aramaMetni = ""
    @State private var aramaAktif = false
    @State private var seciliEmojiFiltresi: String? = nil
    @State private var bildirimMetni = "Kopyalandı"
    
    private var kullanilabilirEmojiler: [String] {
        !settings.seciliEmojiler.isEmpty ? settings.seciliEmojiler : SifreGrubu.varsayilanGruplar.map(\.emoji)
    }
    
    /// Emojileri kayıtlardaki kullanım sayısına göre sıralar (en çoktan en aza)
    private var emojilerKullanimSirasinda: [String] {
        var sayac: [String: Int] = [:]
        for k in kayitlar {
            let emoji = k.grupEmoji.isEmpty ? "📄" : k.grupEmoji
            sayac[emoji, default: 0] += 1
        }
        return kullanilabilirEmojiler.sorted { (a, b) -> Bool in
            let countA = sayac[a, default: 0]
            let countB = sayac[b, default: 0]
            if countA != countB { return countA > countB }
            return kullanilabilirEmojiler.firstIndex(of: a)! < kullanilabilirEmojiler.firstIndex(of: b)!
        }
    }
    
    private var birlestirilmisListe: [ListeOgesi] {
        var items: [ListeOgesi] = []
        items.append(contentsOf: kayitlar.map { .kayit($0) })
        items.append(contentsOf: ayraclar.map { .ayrac($0) })
        return items.sorted { $0.sira < $1.sira }
    }
    
    private var filtrelenenListe: [ListeOgesi] {
        var liste = birlestirilmisListe
        if !aramaMetni.isEmpty {
            liste = liste.filter { og in
                if case .kayit(let k) = og {
                    return k.siteAdi.localizedCaseInsensitiveContains(aramaMetni)
                }
                return false
            }
        }
        if let emoji = seciliEmojiFiltresi {
            liste = liste.filter { og in
                if case .kayit(let k) = og {
                    return (k.grupEmoji.isEmpty ? "📄" : k.grupEmoji) == emoji
                }
                return false
            }
        }
        return liste
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                List {
                    if aramaAktif {
                        Section {
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    Button {
                                        seciliEmojiFiltresi = nil
                                    } label: {
                                        Text("Tümü")
                                            .font(.caption2)
                                            .fontWeight(seciliEmojiFiltresi == nil ? .semibold : .regular)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(seciliEmojiFiltresi == nil ? Color.blue.opacity(0.2) : Color.gray.opacity(0.1))
                                            .clipShape(Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    
                                    ForEach(emojilerKullanimSirasinda, id: \.self) { emoji in
                                        Button {
                                            seciliEmojiFiltresi = seciliEmojiFiltresi == emoji ? nil : emoji
                                        } label: {
                                            Text(emoji)
                                                .font(.body)
                                                .frame(width: 28, height: 28)
                                                .background(seciliEmojiFiltresi == emoji ? Color.blue.opacity(0.3) : Color.gray.opacity(0.1))
                                                .clipShape(Circle())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .frame(minHeight: 32, maxHeight: 32)
                            .listRowInsets(EdgeInsets(top: 0, leading: 12, bottom: 2, trailing: 12))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                        .listSectionSpacing(2)
                    }
                    
                    if filtrelenenListe.isEmpty {
                        Section {
                            ContentUnavailableView(
                                aramaMetni.isEmpty && seciliEmojiFiltresi == nil ? "Kasa Boş" : "Bulunamadı",
                                systemImage: "magnifyingglass"
                            )
                        }
                    }
                    
                    ForEach(Array(filtrelenenListe.enumerated()), id: \.element.id) { index, og in
                        switch og {
                        case .kayit(let kayit):
                            SifreSatiriView(
                                kayit: kayit,
                                acikKayitID: $acikOlanKayitID,
                                listedeGizli: settings.listedeGizli,
                                bildirimTetikle: { msg in gosterBildirim(msg) }
                            )
                            .swipeActions(edge: .leading) {
                                Button {
                                    duzenlenecekKayit = kayit
                                } label: {
                                    Label("Düzenle", systemImage: "pencil")
                                }
                                .tint(.orange)
                            }
                        case .ayrac(let ayrac):
                            AyracSatiriView(ayrac: ayrac)
                                .listRowBackground(Color.gray.opacity(0.08))
                                .swipeActions(edge: .leading) {
                                    Button {
                                        duzenlenecekAyrac = ayrac
                                    } label: {
                                        Label("Düzenle", systemImage: "pencil")
                                    }
                                    .tint(.orange)
                                }
                        }
                    }
                    .onDelete { indexSet in
                        silOge(indexSet: indexSet)
                    }
                    .onMove { source, dest in
                        tasiOge(from: source, to: dest)
                    }
                }
                .environment(\.editMode, $editMode)
                .scrollDismissesKeyboard(.interactively)
                .searchable(
                    text: $aramaMetni,
                    isPresented: $aramaAktif,
                    placement: .navigationBarDrawer(displayMode: .automatic),
                    prompt: "Kayıtlarda Ara"
                )
                
                if bildirimGoster {
                    VStack {
                        Spacer()
                        HStack {
                            Image(systemName: "checkmark")
                            Text(bildirimMetni)
                        }
                        .padding()
                        .background(.ultraThinMaterial)
                        .cornerRadius(30)
                        .padding(.bottom, 50)
                    }
                    .zIndex(100)
                }
            }
            .navigationTitle("Şifrelerim")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: {
                        editMode = .inactive
                        ayarlarAcik = true
                    }) {
                        Image(systemName: "gearshape.fill")
                            .foregroundColor(.gray)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack {
                        if aramaMetni.isEmpty {
                            Button(action: {
                                withAnimation {
                                    if editMode == .active {
                                        editMode = .inactive
                                    } else {
                                        editMode = .active
                                    }
                                }
                            }) {
                                Text(editMode == .active ? "Bitti" : "Sırala")
                            }
                            Button(action: {
                                editMode = .inactive
                                ayracEkleAcik = true
                            }) {
                                Image(systemName: "line.3.horizontal")
                            }
                        }
                        Button(action: {
                            editMode = .inactive
                            acikOlanKayitID = nil
                            ekleAcik = true
                        }) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                        }
                    }
                }
            }
            .sheet(isPresented: $ekleAcik) {
                YeniEkleView()
            }
            .sheet(isPresented: $ayarlarAcik) {
                AyarlarView(anaParolaVarMi: $anaParolaVarMi, kilitAcildi: $kilitAcildi)
            }
            .sheet(isPresented: $ayracEkleAcik) {
                AyracEkleView()
            }
            .sheet(item: $duzenlenecekKayit) { kayit in
                DuzenleView(kayit: kayit)
            }
            .sheet(item: $duzenlenecekAyrac) { ayrac in
                AyracDuzenleView(ayrac: ayrac)
            }
            .task {
                if CryptoHelper.shared.hasLegacyKey() {
                    try? CryptoHelper.shared.runMigrationIfNeeded(context: context)
                }
            }
        }
    }
    
    private func silOge(indexSet: IndexSet) {
        let liste = filtrelenenListe
        for index in indexSet {
            guard index < liste.count else { continue }
            switch liste[index] {
            case .kayit(let k):
                k.silindiMi = true
                k.silinmeTarihi = Date()
            case .ayrac(let a):
                context.delete(a)
            }
        }
        siraYenidenNumarala()
    }
    
    private func tasiOge(from source: IndexSet, to destination: Int) {
        let liste = filtrelenenListe
        guard let srcIdx = source.first, srcIdx < liste.count else { return }
        var sirali = liste
        let tasinan = sirali.remove(at: srcIdx)
        let destIdx = destination > srcIdx ? destination - 1 : destination
        sirali.insert(tasinan, at: min(destIdx, sirali.count))
        
        for (i, og) in sirali.enumerated() {
            switch og {
            case .kayit(let k): k.sira = i
            case .ayrac(let a): a.sira = i
            }
        }
    }
    
    private func siraYenidenNumarala() {
        let liste = birlestirilmisListe
        for (i, og) in liste.enumerated() {
            switch og {
            case .kayit(let k): k.sira = i
            case .ayrac(let a): a.sira = i
            }
        }
    }
    
    private func gosterBildirim(_ mesaj: String = "Kopyalandı") {
        bildirimMetni = mesaj
        withAnimation {
            bildirimGoster = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation {
                bildirimGoster = false
            }
        }
    }
}

// MARK: - Ayraç Satır Görünümü
struct AyracSatiriView: View {
    let ayrac: SifreAyraci
    
    var body: some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(Color.gray.opacity(0.3))
                .frame(height: 1)
            if !ayrac.baslik.isEmpty {
                Text(ayrac.baslik)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundColor(.secondary)
            }
            Rectangle()
                .fill(Color.gray.opacity(0.3))
                .frame(height: 1)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Ayraç Ekle Sheet
struct AyracEkleView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var context
    @State private var baslik = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Başlık (isteğe bağlı)", text: $baslik)
                }
            }
            .navigationTitle("Ayraç Ekle")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ekle") {
                        ayracEkle()
                    }
                }
            }
        }
    }
    
    private func ayracEkle() {
        let kayitlar = (try? context.fetch(FetchDescriptor<SifreKaydi>(predicate: #Predicate { !$0.silindiMi }))) ?? []
        let ayraclar = (try? context.fetch(FetchDescriptor<SifreAyraci>())) ?? []
        let maxSira = (kayitlar.map(\.sira) + ayraclar.map(\.sira)).max() ?? -1
        let ayrac = SifreAyraci(baslik: baslik.trimmingCharacters(in: .whitespacesAndNewlines), sira: maxSira + 1)
        context.insert(ayrac)
        dismiss()
    }
}

// MARK: - Ayraç Düzenle Sheet
struct AyracDuzenleView: View {
    @Environment(\.dismiss) var dismiss
    @Bindable var ayrac: SifreAyraci
    @State private var baslik = ""
    
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Başlık", text: $baslik)
                }
            }
            .navigationTitle("Ayracı Düzenle")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        ayrac.baslik = baslik
                        dismiss()
                    }
                }
            }
            .onAppear {
                baslik = ayrac.baslik
            }
        }
    }
}
