//
//  SifreSatiriView.swift
//  sfr
//
//  Password row view component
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
                    .font(.headline)
                
                if let klasorAdi, !klasorAdi.isEmpty {
                    Label(klasorAdi, systemImage: "folder")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                        .labelStyle(.titleAndIcon)
                }
                
                if !listedeGizli || buSatirAcik {
                    Text(decryptPassword() ?? "Hata")
                        .font(.monospaced(.subheadline)())
                        .foregroundColor(.blue)
                } else {
                    Text("••••••")
                        .foregroundColor(.gray)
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
                    .foregroundColor(.blue)
                    .padding(8)
                    .background(Color.blue.opacity(0.1))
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
                        .foregroundColor(.gray)
                        .padding(8)
                }
                .buttonStyle(BorderlessButtonStyle())
            }
        }
        .contentShape(Rectangle())
    }
    
    private func decryptPassword() -> String? {
        do {
            return try CryptoHelper.shared.decrypt(kayit.sifreliVeri)
        } catch {
            return nil
        }
    }
}
