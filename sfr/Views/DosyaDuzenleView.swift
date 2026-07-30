//
//  DosyaDuzenleView.swift
//  sfr
//
//  Edit password file/folder
//

import SwiftUI

// MARK: - Edit File View
struct DosyaDuzenleView: View {
    @Environment(\.dismiss) var dismiss
    @Bindable var dosya: SifreDosyasi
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
            .navigationTitle("Dosyayı Düzenle")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("İptal") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") {
                        dosya.baslik = baslik.trimmingCharacters(in: .whitespaces)
                        dosya.emoji = emoji
                        dismiss()
                    }
                }
            }
            .onAppear {
                baslik = dosya.baslik
                emoji = dosya.emoji
            }
        }
    }
}
