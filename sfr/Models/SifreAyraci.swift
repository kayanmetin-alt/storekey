//
//  SifreAyraci.swift
//  sfr
//
//  List separator for grouping password records
//

import Foundation
import SwiftData

// MARK: - List Separator Model
@Model
final class SifreAyraci {
    var id: UUID
    var baslik: String
    var sira: Int
    
    init(baslik: String = "", sira: Int = 0) {
        self.id = UUID()
        self.baslik = baslik
        self.sira = sira
    }
}
