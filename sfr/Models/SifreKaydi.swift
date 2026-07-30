//
//  SifreKaydi.swift
//  sfr
//
//  Password record model
//

import Foundation
import SwiftData

// MARK: - Password Record Model
@Model
final class SifreKaydi {
    var id: UUID
    var siteAdi: String
    var sifreliVeri: String
    var tarih: Date
    var gecmisSifreler: [String] = []
    var sira: Int = 0
    var silindiMi: Bool = false
    var silinmeTarihi: Date?
    var grupEmoji: String = "📄"
    var dosyaIciSira: Int = 0
    var dosya: SifreDosyasi?
    
    init(siteAdi: String, sifreliVeri: String, sira: Int = 0, grupEmoji: String = "📄", dosya: SifreDosyasi? = nil) {
        self.id = UUID()
        self.siteAdi = siteAdi
        self.sifreliVeri = sifreliVeri
        self.tarih = Date()
        self.gecmisSifreler = []
        self.sira = sira
        self.grupEmoji = grupEmoji
        self.dosya = dosya
    }
}
