//
//  DosyaEkleView.swift
//  sfr
//
//  Add new password file/folder
//

import SwiftUI
import SwiftData

// MARK: - Add File View
struct DosyaEkleView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.modelContext) private var context
    @State private var baslik = ""
    @State private var emoji = "📁"
    
    private let dosyaEmojileri = ["📁", "📂", "🗂️", "💼", "📋", "📑", "📄", "🗃️"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Dosya Bilgisi") {
                    TextField("Dosya adı", text: $baslik)
                    Picker("Simge", selection: $emoji) {
                        ForEach(dosyaEmojileri, id: \.self) { e in
                            Text(e).tag(e)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .navigationTitle("Dosya Ekle")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Ekle") { dosyaEkle() }
                        .disabled(baslik.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
    
    private func dosyaEkle() {
        let ad = baslik.trimmingCharacters(in: .whitespaces)
        guard !ad.isEmpty else { return }
        let kayitlar = (try? context.fetch(FetchDescriptor<SifreKaydi>())) ?? []
        let ayraclar = (try? context.fetch(FetchDescriptor<SifreAyraci>())) ?? []
        let dosyalar = (try? context.fetch(FetchDescriptor<SifreDosyasi>())) ?? []
        let maxSira = (kayitlar.map(\.sira) + ayraclar.map(\.sira) + dosyalar.map(\.sira)).max() ?? -1
        let dosya = SifreDosyasi(baslik: ad, sira: maxSira + 1, emoji: emoji)
        context.insert(dosya)
        dismiss()
    }
}
