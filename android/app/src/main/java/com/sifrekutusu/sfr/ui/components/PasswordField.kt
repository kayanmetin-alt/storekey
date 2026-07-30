package com.sifrekutusu.sfr.ui.components

import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import com.sifrekutusu.sfr.ui.theme.Ink
import com.sifrekutusu.sfr.ui.theme.InkMuted
import com.sifrekutusu.sfr.ui.theme.OnSlate
import com.sifrekutusu.sfr.ui.theme.OnSlateMuted
import com.sifrekutusu.sfr.ui.theme.SurfaceElevated
import com.sifrekutusu.sfr.ui.theme.TealInk
import com.sifrekutusu.sfr.util.AppConstants

@Composable
fun PasswordField(
    label: String,
    value: String,
    onValueChange: (String) -> Unit,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    allowToggleVisibility: Boolean = true,
    onDarkSurface: Boolean = false,
) {
    var hidden by remember { mutableStateOf(true) }
    val visual = if (hidden) PasswordVisualTransformation() else VisualTransformation.None

    val colors = if (onDarkSurface) {
        OutlinedTextFieldDefaults.colors(
            focusedTextColor = Ink,
            unfocusedTextColor = Ink,
            focusedContainerColor = SurfaceElevated,
            unfocusedContainerColor = SurfaceElevated,
            focusedBorderColor = TealInk,
            unfocusedBorderColor = Color.Transparent,
            focusedLabelColor = TealInk,
            unfocusedLabelColor = InkMuted,
            cursorColor = TealInk,
            focusedTrailingIconColor = InkMuted,
            unfocusedTrailingIconColor = InkMuted,
        )
    } else {
        OutlinedTextFieldDefaults.colors(
            focusedBorderColor = TealInk,
            cursorColor = TealInk,
            focusedLabelColor = TealInk,
        )
    }

    OutlinedTextField(
        value = value,
        onValueChange = { new ->
            val trimmed = if (new.length > AppConstants.MAX_PASSWORD_LENGTH) {
                new.take(AppConstants.MAX_PASSWORD_LENGTH)
            } else new
            onValueChange(trimmed)
        },
        modifier = modifier.fillMaxWidth(),
        label = {
            Text(
                label,
                color = if (onDarkSurface) InkMuted else Color.Unspecified
            )
        },
        enabled = enabled,
        visualTransformation = visual,
        colors = colors,
        trailingIcon = {
            if (allowToggleVisibility) {
                IconButton(onClick = { hidden = !hidden }) {
                    Icon(
                        imageVector = if (hidden) Icons.Filled.VisibilityOff else Icons.Filled.Visibility,
                        contentDescription = null,
                        tint = if (onDarkSurface) InkMuted else OnSlateMuted
                    )
                }
            }
        },
        singleLine = true,
    )
}
