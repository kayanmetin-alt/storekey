# Handoff: independent-reviewer-a v1 → v2
## Mission
Adversarial re-verify of Android SetupScreen wipe race fix; confirm iOS Faz A intact.
## Done
v1 REQUEST_CHANGES: wipe on every !installed emission during multi-edit setup.
## Open tasks
Re-verify items 1–6 only; verdict APPROVE_FOR_COMMIT or REQUEST_CHANGES.
## Decisions (do / don't)
Do not soft-pass. Do not modify code.
## Touched files
(review only) AppStateViewModel.kt, SettingsRepository.kt, SetupScreen.kt, SettingsScreen.kt, KurtarmaView.swift, CryptoHelper.swift
## Risks / traps
false→false mid-setup must not wipe; cold start installed=true must not wipe; delete true→false must wipe.
## Evidence links
Prior REQUEST_CHANGES on SetupScreen multi-edit race.
