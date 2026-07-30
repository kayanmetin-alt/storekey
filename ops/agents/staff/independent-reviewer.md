# Independent Reviewer

**Durum:** active — independent-reviewer-b v3  
**Görev:** Implementer diff’ini adversarial okur  
**Çıktı:** APPROVE_FOR_COMMIT | REQUEST_CHANGES  

Aynı kişi/implementer olamaz. Rotate: v2 REQUEST → v3 re-verify.

Son (Faz B re-verify): REQUEST_CHANGES — password unlock resume OK; biometric/`unlockWithCachedKey` still skips `finishLegacyKeystoreMigration` in the same envelope+cache crash window.
