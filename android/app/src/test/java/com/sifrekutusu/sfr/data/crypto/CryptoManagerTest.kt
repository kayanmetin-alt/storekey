package com.sifrekutusu.sfr.data.crypto

import org.junit.Ignore
import org.junit.Test

/**
 * SKIPPED — CryptoManager uses Android Keystore / Cipher / SecureStore.
 * Needs instrumented (`androidTest`) or Robolectric; not pure JVM unit-testable.
 * Do not enable here without a device/emulator or Robolectric setup.
 */
class CryptoManagerTest {

    @Ignore("Requires Android Keystore — use androidTest / Robolectric, not JVM unit tests")
    @Test
    fun encryptDecrypt_roundtrip_placeholder() {
        // Intentionally empty — see class KDoc.
    }
}
