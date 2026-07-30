# Handoff: Faz A complete → Faz B/C/D

## Done (APPROVE_FOR_COMMIT by reviewer-a-v2)
- iOS: deriveKey throws; fail-closed re-encrypt/migration; recovery re-encrypts; lockout ON; iCloud OFF; honest iCloud UX; full account wipe
- Android: transition wipe + atomic completeSetup; delete confirm; lockout ON; FLAG_SECURE

## Verdict evidence
- reviewer-a v1: REQUEST_CHANGES (wipe race)
- reviewer-a v2: APPROVE_FOR_COMMIT

## Next
- **Faz B (breakpoint — ask user):** wrapped vault key, real KDF, stop plaintext master/recovery secrets, Android password-bound crypto
- Faz C: soft-delete Android, folder search, clipboard expiry, auto-lock label
- Faz D: tests + service layer + docs
