package com.sifrekutusu.sfr.ui

import android.app.Activity
import android.view.WindowManager
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.sifrekutusu.sfr.AppContainer
import com.sifrekutusu.sfr.ui.navigation.AppNavGraph
import com.sifrekutusu.sfr.ui.state.AppStateViewModel
import com.sifrekutusu.sfr.ui.state.AppStateViewModelFactory
import com.sifrekutusu.sfr.ui.theme.SfrTheme

@androidx.compose.runtime.Composable
fun SfrApp(container: AppContainer) {
    CompositionLocalProvider(LocalAppContainer provides container) {
        SfrTheme {
            Surface(modifier = Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
                val vm: AppStateViewModel = viewModel(factory = AppStateViewModelFactory(container))
                val settings by vm.settings.collectAsStateWithLifecycle()
                val unlocked by vm.unlocked.collectAsStateWithLifecycle()

                val activity = LocalContext.current as? Activity
                SideEffect {
                    val window = activity?.window ?: return@SideEffect
                    if (unlocked) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                }

                // Wait for first real DataStore emission before routing (avoids fake installed=false).
                val loaded = settings
                if (loaded == null) {
                    Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                        CircularProgressIndicator()
                    }
                    return@Surface
                }

                var lastInteractionMs by remember { mutableLongStateOf(System.currentTimeMillis()) }
                AppNavGraph(
                    appStateViewModel = vm,
                    settings = loaded,
                    onUserInteraction = {
                        lastInteractionMs = System.currentTimeMillis()
                        vm.recordUserInteraction(lastInteractionMs)
                    },
                )
            }
        }
    }
}
