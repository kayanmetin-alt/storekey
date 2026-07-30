package com.sifrekutusu.sfr.util

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.os.Build
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/**
 * Process-scoped clipboard helper so the clear timer survives leaving VaultListScreen.
 * Clears only if the primary clip still matches the secret we copied.
 */
class ClipboardGuard(context: Context) {
    private val appContext = context.applicationContext
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var clearJob: Job? = null

    private val clipboard: ClipboardManager
        get() = appContext.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager

    fun copySecret(label: String, secret: String) {
        clipboard.setPrimaryClip(ClipData.newPlainText(label, secret))
        clearJob?.cancel()
        clearJob = scope.launch {
            delay(AppConstants.CLIPBOARD_CLEAR_DELAY_MS)
            val current = runCatching {
                clipboard.primaryClip
                    ?.takeIf { it.itemCount > 0 }
                    ?.getItemAt(0)
                    ?.coerceToText(appContext)
                    ?.toString()
            }.getOrNull()
            if (current == secret) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    clipboard.clearPrimaryClip()
                } else {
                    clipboard.setPrimaryClip(ClipData.newPlainText("", ""))
                }
            }
        }
    }
}
