package com.sifrekutusu.sfr.ui

import androidx.compose.runtime.staticCompositionLocalOf
import com.sifrekutusu.sfr.AppContainer

val LocalAppContainer = staticCompositionLocalOf<AppContainer> {
    error("AppContainer not provided")
}

