//
//  OzelSifreAlani.swift
//  sfr
//
//  Custom password field component
//

import SwiftUI

// MARK: - Custom Password Field
struct OzelSifreAlani: View {
    var baslik: String
    @Binding var yazi: String
    var imleciGizle: Bool = false
    var devreDisi: Bool = false
    var maxLength: Int = AppConstants.maxPasswordLength
    
    var body: some View {
        ZStack(alignment: .leading) {
            if yazi.isEmpty {
                Text(LocalizedStringKey(baslik))
                    .foregroundColor(.gray.opacity(0.5))
            } else {
                Text(String(repeating: "•", count: yazi.count))
                    .foregroundColor(devreDisi ? .gray : .primary)
            }
            TextField("", text: $yazi)
                .foregroundColor(.clear)
                .accentColor(imleciGizle ? .clear : .blue)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .textContentType(.none)
                .disabled(devreDisi)
                .onChange(of: yazi) { _, newValue in
                    if newValue.count > maxLength {
                        yazi = String(newValue.prefix(maxLength))
                    }
                }
        }
        .font(.system(size: 18, weight: .medium, design: .monospaced))
        .frame(height: 35)
    }
}
