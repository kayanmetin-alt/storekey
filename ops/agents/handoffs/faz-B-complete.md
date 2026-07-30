# Handoff: Faz B complete

## Done (APPROVE_FOR_COMMIT by independent-reviewer-b v4)
- Wrapped vault key model (iOS + Android): random AES-256 vault key; PBKDF2-HMAC-SHA256 (210k) + per-vault salts; password + recovery wraps
- No plaintext master password / recovery answer in prefs
- Login = unwrap → session vault key; lock → clear session
- Biometric: cached vault key + (Android) resume unfinished Keystore→v2 migration
- Legacy migration fail-closed / resumable (envelope before wipe; Room rewrite; cache after success)
- Tests: iOS CryptoHelper suite; Android CryptoManagerTest (+ existing unit tests)

## Still open / follow-ups
- Design track idle (Calm Vault UI later)
- Full metadata E2E encrypt (separate PR)
- iCloud sync stays default OFF; metadata encrypt debt noted
