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
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.compose.*
import com.snapfast.app.ui.*
import com.snapfast.app.ui.theme.SnapFastTheme

class MainActivity : ComponentActivity() {
    override fun attachBaseContext(base: android.content.Context) = super.attachBaseContext(L10n.wrap(base))

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        L10n.ctx = applicationContext.createConfigurationContext(resources.configuration)
        val app = application as SnapFastApp
        val factory = object : ViewModelProvider.Factory {
            @Suppress("UNCHECKED_CAST")
            override fun <T : ViewModel> create(modelClass: Class<T>): T = MainViewModel(app) as T
        }
        setContent {
            val vm: MainViewModel = viewModel(factory = factory)
            val settings by vm.settings.collectAsState()
            val look by app.appearance.state.collectAsState()
            SnapFastTheme(settings.theme, look.palette, look.gentle) {
                AppScaffold(vm) { plan -> app.billing.purchase(this, plan) }
            }
        }
    }
}

private data class Tab(val route: String, val label: Int, val icon: ImageVector)
private val tabs = listOf(
    Tab("today", R.string.nav_today, Icons.Filled.Today),
    Tab("snap", R.string.nav_add, Icons.Filled.AddAPhoto),
    Tab("timer", R.string.nav_timer, Icons.Filled.Timer),
    Tab("progress", R.string.nav_progress, Icons.Filled.BarChart),
    Tab("settings", R.string.nav_settings, Icons.Filled.Settings),
)

@Composable
fun AppScaffold(vm: MainViewModel, onBuyPremium: (String) -> Unit) {
    val settings by vm.settings.collectAsState()
    var editingProfile by remember { mutableStateOf(false) }
    if (!settings.onboarded || editingProfile) {
        Surface {
            OnboardingScreen(settings.profile,
                onDone = { vm.completeOnboarding(it); editingProfile = false },
                onSkip = if (settings.onboarded) ({ editingProfile = false }) else null,
                appearance = vm.appearance, premium = settings.premium,
                dark = when (settings.theme) { "dark" -> true; "light" -> false; else -> androidx.compose.foundation.isSystemInDarkTheme() })
        }
        return
    }
    val nav = rememberNavController()
    val current by nav.currentBackStackEntryAsState()
    var showPaywall by remember { mutableStateOf(false) }
    val openPaywall = { showPaywall = true }
    val snack = remember { SnackbarHostState() }
    val msg by vm.message.collectAsState()
    LaunchedEffect(msg) { msg?.let { snack.showSnackbar(it); vm.clearMessage() } }
    Scaffold(snackbarHost = { SnackbarHost(snack) }, bottomBar = {
        NavigationBar {
            tabs.forEach { t ->
                NavigationBarItem(selected = current?.destination?.route == t.route,
                    onClick = { nav.navigate(t.route) { launchSingleTop = true; popUpTo("today") } },
                    icon = { Icon(t.icon, null) }, label = { Text(stringResource(t.label)) })
            }
        }
    }) { pad ->
        NavHost(nav, startDestination = "today", modifier = Modifier.padding(pad)) {
            composable("today") { TodayScreen(vm, onSnap = { nav.navigate("snap") }, openPaywall, onJourney = { nav.navigate("journey") }) }
            composable("snap") { SnapScreen(vm, openPaywall) }
            composable("timer") { TimerScreen(vm, openPaywall) }
            composable("progress") { ProgressScreen(vm, openPaywall) { nav.navigate("journey") } }
            composable("journey") { JourneyScreen(vm, openPaywall) }
            composable("settings") { SettingsScreen(vm, openPaywall) { editingProfile = true } }
        }
    }
    if (showPaywall) PaywallDialog(vm, onBuy = { onBuyPremium(it); showPaywall = false }, onDismiss = { showPaywall = false })
}
