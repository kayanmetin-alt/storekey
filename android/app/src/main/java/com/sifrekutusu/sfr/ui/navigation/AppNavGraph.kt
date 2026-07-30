package com.sifrekutusu.sfr.ui.navigation

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.key
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.pointerInput
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleEventObserver
import androidx.navigation.NavType
import androidx.navigation.compose.NavHost
import androidx.navigation.compose.composable
import androidx.navigation.compose.rememberNavController
import androidx.navigation.navArgument
import com.sifrekutusu.sfr.data.settings.SettingsState
import com.sifrekutusu.sfr.ui.screens.login.LoginScreen
import com.sifrekutusu.sfr.ui.screens.recovery.RecoveryScreen
import com.sifrekutusu.sfr.ui.screens.settings.SettingsScreen
import com.sifrekutusu.sfr.ui.screens.setup.SetupScreen
import com.sifrekutusu.sfr.ui.screens.vault.AddEntryScreen
import com.sifrekutusu.sfr.ui.screens.vault.EditEntryScreen
import com.sifrekutusu.sfr.ui.screens.vault.RecycleBinScreen
import com.sifrekutusu.sfr.ui.screens.vault.VaultListScreen
import com.sifrekutusu.sfr.ui.state.AppStateViewModel

@Composable
fun AppNavGraph(
    appStateViewModel: AppStateViewModel,
    settings: SettingsState,
    onUserInteraction: () -> Unit,
) {
    val navController = rememberNavController()
    val lifecycleOwner = LocalLifecycleOwner.current

    val unlocked by appStateViewModel.unlocked.collectAsStateWithLifecycle()
    val hasMasterPassword by appStateViewModel.hasMasterPassword.collectAsStateWithLifecycle()

    DisposableEffect(lifecycleOwner) {
        val observer = LifecycleEventObserver { _, event ->
            if (event == Lifecycle.Event.ON_STOP) {
                appStateViewModel.onAppBackgrounded()
            }
        }
        lifecycleOwner.lifecycle.addObserver(observer)
        onDispose { lifecycleOwner.lifecycle.removeObserver(observer) }
    }

    // start destination chosen to mirror iOS ContentView:
    // setup -> login -> vault (if unlocked)
    val startDestination = remember(settings.installed, hasMasterPassword, unlocked) {
        when {
            !settings.installed || !hasMasterPassword -> Routes.SETUP
            unlocked -> Routes.VAULT
            else -> Routes.LOGIN
        }
    }

    key(startDestination) {
        Box(
            modifier = Modifier
                .fillMaxSize()
                .pointerInput(Unit) {
                    // Any pointer event counts as activity (tap/drag/scroll)
                    awaitPointerEventScope {
                        while (true) {
                            awaitPointerEvent()
                            onUserInteraction()
                        }
                    }
                }
        ) {
            NavHost(
                navController = navController,
                startDestination = startDestination,
            ) {
                composable(Routes.SETUP) {
                    SetupScreen(
                        onSetupCompleted = {
                            appStateViewModel.refreshHasMasterPassword()
                            navController.navigate(Routes.LOGIN) {
                                popUpTo(Routes.SETUP) { inclusive = true }
                            }
                        }
                    )
                }

                composable(Routes.LOGIN) {
                    LoginScreen(
                        onUnlock = {
                            appStateViewModel.unlock()
                            navController.navigate(Routes.VAULT) {
                                popUpTo(Routes.LOGIN) { inclusive = true }
                            }
                        },
                        onGoRecovery = { navController.navigate(Routes.RECOVERY) },
                    )
                }

                composable(Routes.RECOVERY) {
                    RecoveryScreen(
                        onDone = { navController.popBackStack() }
                    )
                }

                composable(Routes.VAULT) {
                    VaultListScreen(
                        onLock = {
                            appStateViewModel.lock()
                            navController.navigate(Routes.LOGIN) {
                                popUpTo(Routes.VAULT) { inclusive = true }
                            }
                        },
                        onOpenSettings = { navController.navigate(Routes.SETTINGS) },
                        onOpenAdd = { navController.navigate(Routes.ADD) },
                        onOpenEdit = { id -> navController.navigate("${Routes.EDIT}/$id") },
                    )
                }

                composable(Routes.ADD) {
                    AddEntryScreen(
                        onDone = { navController.popBackStack() }
                    )
                }

                composable(
                    route = Routes.EDIT_ROUTE,
                    arguments = listOf(navArgument(Routes.EDIT_ID_ARG) { type = NavType.StringType })
                ) {
                    EditEntryScreen(
                        recordId = it.arguments?.getString(Routes.EDIT_ID_ARG).orEmpty(),
                        onDone = { navController.popBackStack() }
                    )
                }

                composable(Routes.SETTINGS) {
                    SettingsScreen(
                        onDone = {
                            appStateViewModel.refreshHasMasterPassword()
                            if (!appStateViewModel.hasMasterPassword.value) {
                                appStateViewModel.lock()
                                navController.navigate(Routes.SETUP) {
                                    popUpTo(Routes.SETTINGS) { inclusive = true }
                                }
                            } else {
                                navController.popBackStack()
                            }
                        },
                        onAccountDeleted = {
                            appStateViewModel.refreshHasMasterPassword()
                            appStateViewModel.lock()
                            navController.navigate(Routes.SETUP) {
                                popUpTo(Routes.SETTINGS) { inclusive = true }
                            }
                        },
                        onOpenRecycleBin = { navController.navigate(Routes.RECYCLE_BIN) },
                    )
                }

                composable(Routes.RECYCLE_BIN) {
                    RecycleBinScreen(
                        onDone = { navController.popBackStack() }
                    )
                }
            }
        }
    }
}

