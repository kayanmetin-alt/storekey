# Handoff: Faz D — iOS unit tests (implementer-ios-d v1)

## Mission
Minimal high-value XCTest target for PasswordValidator, CryptoHelper (Keychain-free), SettingsManager lockout. No Faz B. No commit/push.

## Done
- Target **Şifre KasasıTests** wired in `Şifre Kasası.xcodeproj` + shared scheme TestAction
- `sfrTests/`: PasswordValidator, CryptoHelper, SettingsManagerLockout tests
- `SettingsManager.init(userDefaults:)` for disposable suite injection
- `ValidationError: Equatable`; app `PRODUCT_MODULE_NAME = sfr`
- Docs: `YAPILAN_DEGISIKLIKLER.md` DI/production-ready claims toned down; this handoff + `sfrTests/README.md`

## Evidence
`xcodebuild test` → **TEST SUCCEEDED** (19 cases) with `-derivedDataPath /tmp/sfr-dd` on iPhone 17 Pro simulator.

## How to run
See `sfrTests/README.md`. Desktop/iCloud File Provider xattrs break codesign if DerivedData stays under Desktop — use `/tmp/sfr-dd` or a non-synced DerivedData path.

## Decisions (do / don't)
- Do: Keychain-free crypto tests (`deriveKey` + key-parameter encrypt/decrypt)
- Do: Fresh UserDefaults suite for lockout
- Don't: Faz B crypto redesign
- Don't: Self-pass — needs independent-reviewer

## Touched files
- `sfr/SettingsManager.swift`, `sfr/Errors.swift`
- `Şifre Kasası.xcodeproj/project.pbxproj`
- `Şifre Kasası.xcodeproj/xcshareddata/xcschemes/Şifre Kasası.xcscheme`
- `sfrTests/*.swift`, `sfrTests/README.md`
- `YAPILAN_DEGISIKLIKLER.md`
- `ops/agents/handoffs/faz-D-ios-tests.md`, `ops/agents/roster.yaml`

## Open / next
- Independent review of Faz D iOS tests
- Optional: Android unit tests for PasswordValidator / lockout parity
- Faz B still user breakpoint
