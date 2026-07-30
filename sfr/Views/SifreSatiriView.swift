//
//  SifreSatiriView.swift
//  sfr
//
//  Password row view component — Calm Vault
//

import SwiftUI

// MARK: - Password Row View
struct SifreSatiriView: View {
    let kayit: SifreKaydi
    @Binding var acikKayitID: UUID?
    var listedeGizli: Bool
    var bildirimTetikle: (String) -> Void
    /// Shown under the site name when result is inside a folder (e.g. search).
    var klasorAdi: String? = nil
    
    var buSatirAcik: Bool {
        acikKayitID == kayit.id
    }
    
    var sifreGorunur: Bool {
        !listedeGizli || buSatirAcik
    }
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(kayit.siteAdi)
                    .font(VaultFont.headline(17))
                    .foregroundStyle(VaultColor.ink)
                
                if let klasorAdi, !klasorAdi.isEmpty {
                    Label(klasorAdi, systemImage: "folder")
                        .font(VaultFont.caption(11))
                        .foregroundStyle(VaultColor.inkMuted)
                        .labelStyle(.titleAndIcon)
                }
                
                if !listedeGizli || buSatirAcik {
                    Text(decryptPassword() ?? "Hata")
                        .font(VaultFont.mono(14))
                        .foregroundStyle(VaultColor.accent)
                } else {
                    Text("••••••")
                        .foregroundStyle(VaultColor.inkMuted)
                }
            }
            
            Spacer()
            
            Text(kayit.grupEmoji.isEmpty ? "📄" : kayit.grupEmoji)
                .font(.title3)
                .frame(width: 32, height: 32)
            
            Button(action: {
                if let pass = decryptPassword() {
                    UIPasteboard.general.setExpiringString(pass)
                    bildirimTetikle("Kopyalandı")
                }
            }) {
                Image(systemName: "doc.on.doc")
                    .foregroundStyle(VaultColor.accent)
                    .padding(8)
                    .background(VaultColor.accent.opacity(0.12))
                    .clipShape(Circle())
            }
            .buttonStyle(BorderlessButtonStyle())
            
            if listedeGizli {
                Button(action: {
                    withAnimation {
                        acikKayitID = buSatirAcik ? nil : kayit.id
                    }
                }) {
                    Image(systemName: buSatirAcik ? "eye.slash" : "eye")
                        .foregroundStyle(VaultColor.inkMuted)
                        .padding(8)
                }
                .buttonStyle(BorderlessButtonStyle())
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
    
    private func decryptPassword() -> String? {
        try? CryptoHelper.shared.decrypt(kayit.sifreliVeri)
    }
}
