//
//  Extensions.swift
//  sfr
//
//  Utility extensions
//

import SwiftUI
import UIKit
import UniformTypeIdentifiers

// MARK: - View Extensions
extension View {
    /// Klavyeyi gizler
    func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

// MARK: - Secure Pasteboard
extension UIPasteboard {
    /// Copies a secret with an expiration when available (iOS 16+); otherwise clears after the same delay.
    func setExpiringString(_ string: String, expirationSeconds: TimeInterval = AppConstants.clipboardExpiry) {
        if #available(iOS 16.0, *) {
            let expirationDate = Date().addingTimeInterval(expirationSeconds)
            setItems(
                [[UTType.utf8PlainText.identifier: string]],
                options: [.expirationDate: expirationDate]
            )
        } else {
            self.string = string
            DispatchQueue.main.asyncAfter(deadline: .now() + expirationSeconds) { [weak self] in
                guard let self, self.string == string else { return }
                self.string = nil
            }
        }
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
