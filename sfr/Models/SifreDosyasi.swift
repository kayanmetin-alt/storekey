//
//  SifreDosyasi.swift
//  sfr
//
//  Password folder/file model - contains multiple password records
//

import Foundation
import SwiftData

// MARK: - Password File/Folder Model
@Model
final class SifreDosyasi: Identifiable {
    var id: UUID
    var baslik: String
    var sira: Int
    var emoji: String
    @Relationship(deleteRule: .nullify, inverse: \SifreKaydi.dosya)
    var kayitlar: [SifreKaydi]?
    
    init(baslik: String = "", sira: Int = 0, emoji: String = "📁") {
        self.id = UUID()
        self.baslik = baslik
        self.sira = sira
        self.emoji = emoji
    }
}
