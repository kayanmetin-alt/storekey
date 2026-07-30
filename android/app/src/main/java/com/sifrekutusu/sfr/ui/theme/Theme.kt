package com.sifrekutusu.sfr.ui.theme

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush

private val LightScheme = lightColorScheme(
    primary = TealInk,
    onPrimary = OnSlate,
    primaryContainer = TealInkSoft.copy(alpha = 0.18f),
    onPrimaryContainer = Ink,
    secondary = SlateLift,
    onSecondary = OnSlate,
    background = Surface,
    onBackground = Ink,
    surface = SurfaceElevated,
    onSurface = Ink,
    onSurfaceVariant = InkMuted,
    error = Danger,
    onError = OnSlate,
    outline = InkMuted.copy(alpha = 0.35f),
)

@Composable
fun SfrTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = LightScheme,
        typography = VaultTypography,
        content = content,
    )
}

@Composable
fun LockAtmosphere(modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    Box(
        modifier = modifier
            .fillMaxSize()
            .background(
                Brush.linearGradient(
                    colors = listOf(SlateDeep, Slate, SlateLift.copy(alpha = 0.92f)),
                )
            )
    ) {
        content()
    }
}

@Composable
fun VaultAtmosphere(modifier: Modifier = Modifier, content: @Composable () -> Unit) {
    Box(
        modifier = modifier
            .fillMaxSize()
            .background(
                Brush.verticalGradient(
                    colors = listOf(
                        Surface,
                        ColorVaultMist,
                        ColorVaultMistDeep,
                    )
                )
            )
    ) {
        content()
    }
}

private val ColorVaultMist = androidx.compose.ui.graphics.Color(0xFFEDF2F1)
private val ColorVaultMistDeep = androidx.compose.ui.graphics.Color(0xFFE6F0EE)
