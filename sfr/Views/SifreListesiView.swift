//
//  SifreListesiView.swift
//  sfr
//
//  Password list view with search and management
//

import SwiftUI
import SwiftData

// MARK: - Password List View
struct SifreListesiView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \SifreKaydi.sira, order: .forward) var kayitlar: [SifreKaydi]
    @Binding var kilitAcildi: Bool
    @Binding var anaParolaVarMi: Bool
    @StateObject private var settings = SettingsManager.shared
    
    @State private var ekleAcik = false
    @State private var ayarlarAcik = false
    @State private var acikOlanKayitID: UUID? = nil
    @State private var bildirimGoster = false
    @State private var duzenlenecekKayit: SifreKaydi? = nil
    @State private var editMode: EditMode = .inactive
    @State private var aramaMetni = ""
    
    var filtrelenenKayitlar: [SifreKaydi] {
        if aramaMetni.isEmpty {
            return kayitlar
        } else {
            return kayitlar.filter { $0.siteAdi.localizedCaseInsensitiveContains(aramaMetni) }
        }
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                List {
                    if filtrelenenKayitlar.isEmpty {
                        ContentUnavailableView(
                            aramaMetni.isEmpty ? "Kasa Boş" : "Bulunamadı",
                            systemImage: "magnifyingglass"
                        )
                    }
                    
                    ForEach(filtrelenenKayitlar) { kayit in
                        SifreSatiriView(
                            kayit: kayit,
                            acikKayitID: $acikOlanKayitID,
                            listedeGizli: settings.listedeGizli,
                            bildirimTetikle: { gosterBildirim() }
                        )
                        .swipeActions(edge: .leading) {
                            Button {
                                duzenlenecekKayit = kayit
                            } label: {
                                Label("Düzenle", systemImage: "pencil")
                            }
                            .tint(.orange)
                        }
                    }
                    .onDelete { indexSet in
                        indexSet.forEach { index in
                            context.delete(kayitlar[index])
                        }
                    }
                    .onMove(perform: move)
                }
                .environment(\.editMode, $editMode)
                .scrollDismissesKeyboard(.interactively)
                .searchable(
                    text: $aramaMetni,
                    placement: .navigationBarDrawer(displayMode: .automatic),
                    prompt: "Kayıtlarda Ara"
                )
                
                if bildirimGoster {
                    VStack {
                        Spacer()
                        HStack {
                            Image(systemName: "checkmark")
                            Text("Kopyalandı")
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
            .sheet(item: $duzenlenecekKayit) { kayit in
                DuzenleView(kayit: kayit)
            }
        }
    }
    
    private func gosterBildirim() {
        withAnimation {
            bildirimGoster = true
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            withAnimation {
                bildirimGoster = false
            }
        }
    }
    
    private func move(from source: IndexSet, to destination: Int) {
        var siraliKayitlar = kayitlar
        siraliKayitlar.move(fromOffsets: source, toOffset: destination)
        for (index, item) in siraliKayitlar.enumerated() {
            item.sira = index
        }
    }
}
