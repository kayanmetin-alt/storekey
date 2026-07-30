//
//  DosyaSatiriView.swift
//  sfr
//
//  Password file/folder row view
//

import SwiftUI

// MARK: - File Row View
struct DosyaSatiriView: View {
    let dosya: SifreDosyasi
    
    private var kayitSayisi: Int {
        dosya.kayitlar?.count ?? 0
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Text(dosya.emoji)
                .font(.title2)
                .frame(width: 36, height: 36)
                .background(Color.blue.opacity(0.15))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            
            VStack(alignment: .leading, spacing: 2) {
                Text(dosya.baslik.isEmpty ? "Yeni Dosya" : dosya.baslik)
                    .font(.headline)
                Text("\(kayitSayisi) kayıt")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }
}
