package com.sifrekutusu.sfr.util

import org.junit.Assert.assertEquals
import org.junit.Test

/** Pure constant checks — soft-delete / recycle-bin retention. */
class AppConstantsTest {

    @Test
    fun recycleBinRetention_is30Days() {
        val dayMs = 24L * 60 * 60 * 1000
        assertEquals(30L * dayMs, AppConstants.RECYCLE_BIN_RETENTION_MS)
        assertEquals(30, AppConstants.RECYCLE_BIN_RETENTION_MS / dayMs)
    }

    @Test
    fun passwordPolicy_matchesIosParity() {
        assertEquals(8, AppConstants.MIN_PASSWORD_LENGTH)
        assertEquals(64, AppConstants.MAX_PASSWORD_LENGTH)
        assertEquals(true, AppConstants.REQUIRE_UPPERCASE)
        assertEquals(true, AppConstants.REQUIRE_LOWERCASE)
        assertEquals(true, AppConstants.REQUIRE_NUMBERS)
        assertEquals(false, AppConstants.REQUIRE_SPECIAL)
    }
}
