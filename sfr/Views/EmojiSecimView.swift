//
//  EmojiSecimView.swift
//  sfr
//
//  Settings view for selecting which emojis appear when adding password records
//

import SwiftUI

// MARK: - Emoji Selection View
struct EmojiSecimView: View {
    @StateObject private var settings = SettingsManager.shared
    
    var body: some View {
        Form {
            Section {
                Text("Kullanmak istediğiniz emojilere dokunun. Seçili emojiler kayıt eklerken/düzenlerken görünecektir.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Section(header: Text("Tüm Emojiler")) {
                LazyVGrid(columns: [
                    GridItem(.adaptive(minimum: 50), spacing: 12)
                ], spacing: 12) {
                    ForEach(SifreGrubu.tumEmojiler, id: \.self) { emoji in
                        Button {
                            toggleEmoji(emoji)
                        } label: {
                            Text(emoji)
                                .font(.title)
                                .frame(width: 50, height: 50)
                                .background(settings.seciliEmojiler.contains(emoji) ? Color.blue.opacity(0.3) : Color.gray.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 8)
            }
            
            Section {
                Button("Varsayılana Dön") {
                    settings.seciliEmojiler = SifreGrubu.varsayilanGruplar.map(\.emoji)
                }
            }
        }
        .navigationTitle("Emoji Seçimi")
    }
    
    private func toggleEmoji(_ emoji: String) {
        var list = settings.seciliEmojiler
        if list.contains(emoji) {
            if list.count > 1 {
                list.removeAll { $0 == emoji }
                settings.seciliEmojiler = list
            }
        } else {
            list.append(emoji)
            list.sort { e1, e2 in
                let idx1 = SifreGrubu.tumEmojiler.firstIndex(of: e1) ?? 999
                let idx2 = SifreGrubu.tumEmojiler.firstIndex(of: e2) ?? 999
                return idx1 < idx2
            }
            settings.seciliEmojiler = list
        }
    }
}
