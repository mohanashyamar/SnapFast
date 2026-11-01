package com.snapfast.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.compose.*
import com.snapfast.app.ui.*
import com.snapfast.app.ui.theme.SnapFastTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        val app = application as SnapFastApp
        val factory = object : ViewModelProvider.Factory {
            @Suppress("UNCHECKED_CAST")
            override fun <T : ViewModel> create(modelClass: Class<T>): T = MainViewModel(app) as T
        }
        setContent {
            SnapFastTheme {
                val vm: MainViewModel = viewModel(factory = factory)
                AppScaffold(vm) { plan -> app.billing.purchase(this, plan) }
            }
        }
    }
}

private data class Tab(val route: String, val label: String, val icon: ImageVector)
private val tabs = listOf(
    Tab("today", "Today", Icons.Filled.Today),
    Tab("snap", "Snap", Icons.Filled.CameraAlt),
    Tab("timer", "Timer", Icons.Filled.Timer),
    Tab("progress", "Progress", Icons.Filled.BarChart),
    Tab("settings", "Settings", Icons.Filled.Settings),
)

@Composable
fun AppScaffold(vm: MainViewModel, onBuyPremium: (String) -> Unit) {
    val settings by vm.settings.collectAsState()
    var editingProfile by remember { mutableStateOf(false) }
    if (!settings.onboarded || editingProfile) {
        Surface {
            OnboardingScreen(settings.profile,
                onDone = { vm.completeOnboarding(it); editingProfile = false },
                onSkip = if (settings.onboarded) ({ editingProfile = false }) else null)
        }
        return
    }
    val nav = rememberNavController()
    val current by nav.currentBackStackEntryAsState()
    var showPaywall by remember { mutableStateOf(false) }
    val openPaywall = { showPaywall = true }
    Scaffold(bottomBar = {
        NavigationBar {
            tabs.forEach { t ->
                NavigationBarItem(selected = current?.destination?.route == t.route,
                    onClick = { nav.navigate(t.route) { launchSingleTop = true; popUpTo("today") } },
                    icon = { Icon(t.icon, null) }, label = { Text(t.label) })
            }
        }
    }) { pad ->
        NavHost(nav, startDestination = "today", modifier = Modifier.padding(pad)) {
            composable("today") { TodayScreen(vm, onSnap = { nav.navigate("snap") }, openPaywall) }
            composable("snap") { SnapScreen(vm, openPaywall) }
            composable("timer") { TimerScreen(vm, openPaywall) }
            composable("progress") { ProgressScreen(vm, openPaywall) }
            composable("settings") { SettingsScreen(vm, openPaywall) { editingProfile = true } }
        }
    }
    if (showPaywall) PaywallDialog(vm, onBuy = { onBuyPremium(it); showPaywall = false }, onDismiss = { showPaywall = false })
}
