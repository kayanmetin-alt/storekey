# Security

**Durum:** idle (Faz B APPROVE_FOR_COMMIT — wrapped vault key on iOS + Android)  
**Görev:** KDF, secret storage, biometric, sync, clipboard, lockout  

## Faz B model (landed)
- Random AES-256 vault key + PBKDF2-HMAC-SHA256 (210k) wraps (password + recovery)
- No plaintext master password / recovery answer in prefs
- Biometric: vault key cache; Android resumes unfinished Keystore→v2 migration on cached unlock
- Android lock clears session key (crypto boundary)
- Legacy migration: envelope durable before Keystore wipe; Room rewrite; cache after success; fail-closed resume

Yeniden çağır: metadata E2E encrypt follow-up or post-merge regress.
