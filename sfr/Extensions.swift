//
//  Extensions.swift
//  sfr
//
//  Utility extensions
//

import SwiftUI

// MARK: - View Extensions
extension View {
    /// Klavyeyi gizler
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - Character Extensions
extension Character {
    var isUppercase: Bool {
        return self.isLetter && self.uppercased() == String(self)
    }
    
    var isLowercase: Bool {
        return self.isLetter && self.lowercased() == String(self)
    }
}
