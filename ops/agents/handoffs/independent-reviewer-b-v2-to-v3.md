# Handoff: independent-reviewer-b v2 → v3
## Mission
Re-verify Android Keystore→v2 migration resume after envelope commit.

## Done
- v2: REQUEST_CHANGES — no resume if envelope committed and Room rewrite incomplete
- Implementer added unlockWithPassword → finishLegacyKeystoreMigration; updateAll @Transaction; reencrypt skip

## Open tasks
- unlockWithCachedKey / biometric must also finish migration when legacyKeystore.hasKey()
- On finish failure after setSessionKey, clear session (and ideally not leave false “wrong password” with open session)
- pastEncrypted skip should verify with vaultKey like primary ciphertext

## Decisions (do / don't)
- Do not APPROVE until biometric/cached unlock shares the resume path (same crash window: envelope+cache before Room/wipe)
- Password-path resume itself is structurally correct

## Touched files
- android/.../VaultAuth.kt (reviewed)
- android/.../PasswordDao.kt (updateAll @Transaction)
- android/.../LoginScreen.kt (biometric → unlockWithCachedKey)

## Risks / traps
- migrateFromLegacyKeystore caches vault key before Room write → biometric can unlock mid-migration

## Evidence links
- Prior: staff/independent-reviewer.md (v2 REQUEST)
