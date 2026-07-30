# Handoff: Faz B crypto redesign (for reviewer)

## Model
- Random AES-256 vault key
- PBKDF2-HMAC-SHA256 (210k) + per-vault salts
- Password wrap + recovery wrap in Keychain / EncryptedSharedPreferences envelope v2
- No plaintext master password; recovery answer not in UserDefaults/DataStore
- Biometric uses cached vault key (not password)
- Password change / recovery = re-wrap only (no record re-encrypt)
- Legacy migration on unlock (iOS password-derived; Android Keystore)

## Evidence of tests
- iOS: TEST SUCCEEDED (Şifre KasasıTests)
- Android: testDebugUnitTest BUILD SUCCESSFUL (includes CryptoManager wrap tests)
