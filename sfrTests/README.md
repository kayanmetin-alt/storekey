# sfrTests (iOS unit tests)

XCTest target for pure logic: `PasswordValidator`, `CryptoHelper` (Keychain-free), `SettingsManager` lockout helpers.

## Run

Prefer DerivedData **outside** Desktop/iCloud (File Provider xattrs break `codesign`):

```bash
cd /path/to/sfr
xcodebuild test \
  -project "Şifre Kasası.xcodeproj" \
  -scheme "Şifre Kasası" \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -derivedDataPath /tmp/sfr-dd \
  -only-testing:"Şifre KasasıTests"
```

Or in Xcode: **Product → Test** (⌘U). If codesign fails with “resource fork…”, set Derived Data to a local non-synced path (Xcode → Settings → Locations).

## Notes

- App module: `sfr` (`PRODUCT_MODULE_NAME`) → `@testable import sfr`.
- Crypto: `deriveKey` + `encrypt(_:with:)` / `decrypt(_:with:)`; session roundtrip uses in-memory `setSession`/`clearSession` only.
- Lockout: injected `UserDefaults(suiteName:)` — does not touch `.standard`.
- `deriveKey`’s `invalidData` throw is effectively unreachable for normal Swift `String` UTF-8; tests cover determinism + wrong-key/invalid ciphertext throws.
