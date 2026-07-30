# Handoff: coordinator → implementers (Faz A)

## Mission
Apply Faz A emergency security/data fixes. No Faz B wrapped-key redesign in this slice.

## Decisions (locked)
- Recovery (iOS): decrypt with OLD keychain password, `reEncryptAllRecords`, then new password (do not disable recovery).
- iCloud: default OFF; remove fake backup theater / prefer no `exit(0)`.
- Android: wipe only after confirmed settings load shows `installed=false`, never on placeholder `SettingsState()`.
- Crypto fail-closed: no random key fallback; no `catch { continue }` on re-encrypt/migration.
- Account delete: also delete `SifreDosyasi` + clear recovery Q&A/settings secrets.
- Lockout default ON (both platforms).
- Android delete: confirmation dialog (soft-delete = Faz C).

## Open tasks
See coordinator Faz A checklist.

## Risks
- Recovery must read old password BEFORE overwrite.
- Android `stateIn` initial value is the wipe bug trigger.
