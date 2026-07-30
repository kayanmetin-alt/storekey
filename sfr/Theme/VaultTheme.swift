//
//  VaultTheme.swift
//  Calm Vault design tokens — visual layer only
//

import SwiftUI

enum VaultColor {
    /// Dark slate lock plane (not pure black)
    static let slate = Color(red: 0.11, green: 0.14, blue: 0.17)       // #1C242B
    static let slateDeep = Color(red: 0.08, green: 0.10, blue: 0.12)   // #141A1F
    static let slateLift = Color(red: 0.16, green: 0.20, blue: 0.24)   // #29333D

    /// Teal-ink accent
    static let accent = Color(red: 0.06, green: 0.42, blue: 0.42)      // #0F6B6B
    static let accentSoft = Color(red: 0.12, green: 0.52, blue: 0.50)  // #1F857F

    /// Light-first vault surfaces
    static let surface = Color(red: 0.96, green: 0.97, blue: 0.97)     // #F5F7F7
    static let surfaceElevated = Color.white
    static let ink = Color(red: 0.12, green: 0.16, blue: 0.18)         // #1F292E
    static let inkMuted = Color(red: 0.40, green: 0.45, blue: 0.48)    // #66737A
    static let danger = Color(red: 0.72, green: 0.22, blue: 0.22)      // #B83838
    static let success = Color(red: 0.18, green: 0.55, blue: 0.40)     // #2E8C66

    static let onSlate = Color(red: 0.95, green: 0.96, blue: 0.96)
    static let onSlateMuted = Color(red: 0.70, green: 0.74, blue: 0.76)
    static let fieldFill = Color.white
}

enum VaultFont {
    static func brand(_ size: CGFloat) -> Font {
        .system(size: size, weight: .semibold, design: .serif)
    }

    static func headline(_ size: CGFloat = 22) -> Font {
        .system(size: size, weight: .semibold, design: .rounded)
    }

    static func body(_ size: CGFloat = 16) -> Font {
        .system(size: size, weight: .regular, design: .rounded)
    }

    static func caption(_ size: CGFloat = 13) -> Font {
        .system(size: size, weight: .medium, design: .rounded)
    }

    static func mono(_ size: CGFloat = 18) -> Font {
        .system(size: size, weight: .medium, design: .monospaced)
    }
}

struct VaultAtmosphere: View {
    enum Kind { case lock, vault }

    var kind: Kind = .vault

    var body: some View {
        Group {
            switch kind {
            case .lock:
                LinearGradient(
                    colors: [VaultColor.slateDeep, VaultColor.slate, VaultColor.slateLift.opacity(0.85)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            case .vault:
                LinearGradient(
                    colors: [
                        VaultColor.surface,
                        Color(red: 0.93, green: 0.95, blue: 0.95),
                        Color(red: 0.90, green: 0.94, blue: 0.93)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            }
        }
        .ignoresSafeArea()
    }
}

struct VaultPrimaryButtonStyle: ButtonStyle {
    var filled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 17, weight: .semibold, design: .rounded))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(filled ? VaultColor.accent : Color.clear)
            .foregroundStyle(filled ? Color.white : VaultColor.accentSoft)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .opacity(configuration.isPressed ? 0.88 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension View {
    func vaultLockFieldChrome(isError: Bool = false) -> some View {
        self
            .padding(14)
            .background(VaultColor.fieldFill)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isError ? VaultColor.danger : Color.clear, lineWidth: 1.5)
            )
    }
}
