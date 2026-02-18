package com.sifrekutusu.sfr.ui

import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.sifrekutusu.sfr.AppContainer
import com.sifrekutusu.sfr.ui.navigation.AppNavGraph
import com.sifrekutusu.sfr.ui.state.AppStateViewModel
import com.sifrekutusu.sfr.ui.state.AppStateViewModelFactory

@androidx.compose.runtime.Composable
fun SfrApp(container: AppContainer) {
    CompositionLocalProvider(LocalAppContainer provides container) {
        MaterialTheme {
            Surface(modifier = Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
                val vm: AppStateViewModel = viewModel(factory = AppStateViewModelFactory(container))
                val settings by vm.settings.collectAsStateWithLifecycle()

                // Root-level pointer events update this; VM also has its own timer.
                var lastInteractionMs by remember { mutableLongStateOf(System.currentTimeMillis()) }
                AppNavGraph(
                    appStateViewModel = vm,
                    settings = settings,
                    onUserInteraction = {
                        lastInteractionMs = System.currentTimeMillis()
                        vm.recordUserInteraction(lastInteractionMs)
                    },
                )
            }
        }
    }
}

