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
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.lifecycle.ViewModel
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.material3.windowsizeclass.*
import androidx.lifecycle.ViewModelProvider
import androidx.lifecycle.viewmodel.compose.viewModel
import androidx.navigation.compose.*
import com.snapfast.app.ui.*
import com.snapfast.app.ui.theme.SnapFastTheme

class MainActivity : ComponentActivity() {
    override fun attachBaseContext(base: android.content.Context) = super.attachBaseContext(L10n.wrap(base))

    private var gendered: android.content.res.Resources? = null
    override fun getResources(): android.content.res.Resources {
        val base = super.getResources()
        if (!ArabicAddress.feminine(this.baseContext ?: return base)) return base
        return gendered ?: ArabicAddress.Gendered(applicationContext, base).also { gendered = it }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        L10n.ctx = applicationContext.createConfigurationContext(resources.configuration)
        val app = application as SnapFastApp
        val factory = object : ViewModelProvider.Factory {
            @Suppress("UNCHECKED_CAST")
            override fun <T : ViewModel> create(modelClass: Class<T>): T = MainViewModel(app) as T
        }
        if (BuildConfig.DEBUG) intent?.let { i -> // screenshot helpers (debug builds only)
            i.getStringExtra("sf_theme")?.let { v -> app.settings.update { it.copy(themeId = v) } }
            i.getStringExtra("sf_mode")?.let { v -> app.settings.update { it.copy(theme = v) } }
            i.getStringExtra("sf_fast_h")?.toDoubleOrNull()?.let { h -> app.settings.update { it.copy(activeFastStart = System.currentTimeMillis() - (h * 3_600_000).toLong()) } }
            debugRoute = i.getStringExtra("sf_route")
        }
        setContent {
            val vm: MainViewModel = viewModel(factory = factory)
            val settings by vm.settings.collectAsStateWithLifecycle()
            val look by app.appearance.state.collectAsStateWithLifecycle()
            SnapFastTheme(settings.theme, look.palette, look.gentle || settings.edSafeguard, look.matchPhone, vm.persona(settings).faith) {
                @OptIn(ExperimentalMaterial3WindowSizeClassApi::class)
                val wide = calculateWindowSizeClass(this).widthSizeClass >= WindowWidthSizeClass.Medium
                AppScaffold(vm, wide) { plan -> app.billing.purchase(this, plan) }
            }
        }
    }
}

private data class Tab(val route: String, val label: Int, val icon: ImageVector)
private val tabs = listOf(
    Tab("today", R.string.nav_today, Icons.Filled.Today),
    // v1.1: three tabs. Timer lives in Today; Settings opens from Me.
    Tab("snap", R.string.v11_nav_journal, Icons.Filled.AddAPhoto),
    Tab("progress", R.string.v11_nav_me, Icons.Filled.Person),
)

@Composable
fun AppScaffold(vm: MainViewModel, wide: Boolean = false, onBuyPremium: (String) -> Unit) {
    val settings by vm.settings.collectAsStateWithLifecycle()
    var editingProfile by remember { mutableStateOf(false) }
    var quizOpen by rememberSaveable { mutableStateOf(false) }
    if (settings.onboarded && !editingProfile && !settings.medAck) {
        Surface { com.snapfast.app.ui.HealthCheckScreen(vm) }
        return
    }
    if (settings.onboarded && !editingProfile && (!settings.quizDone || quizOpen)) {
        var quizPaywall by remember { mutableStateOf(false) }
        Surface { com.snapfast.app.ui.QuizScreen(vm, onCompare = { quizPaywall = true }) { quizOpen = false; vm.updateSettings { it.copy(quizDone = true) } } }
        if (quizPaywall) PaywallDialog(vm, onBuy = { onBuyPremium(it); quizPaywall = false }, onDismiss = { quizPaywall = false })
        return
    }
    if (!settings.onboarded || editingProfile) {
        Surface {
            OnboardingScreen(settings.profile,
                onDone = { vm.completeOnboarding(it); editingProfile = false },
                onSkip = if (settings.onboarded) ({ editingProfile = false }) else null,
                appearance = vm.appearance, premium = settings.premium,
                yearlyPrice = com.snapfast.app.ui.yearlyPriceLabel(vm.billing.plans.collectAsStateWithLifecycle().value),
                dark = when (settings.theme) { "dark" -> true; "light" -> false; else -> androidx.compose.foundation.isSystemInDarkTheme() })
        }
        return
    }
    val nav = rememberNavController()
    val current by nav.currentBackStackEntryAsState()
    LaunchedEffect(Unit) { debugRoute?.let { r -> debugRoute = null; nav.navigate(r) } }
    var showPaywall by remember { mutableStateOf(false) }
    val openPaywall = { showPaywall = true }
    val snack = remember { SnackbarHostState() }
    val msg by vm.message.collectAsStateWithLifecycle()
    LaunchedEffect(msg) { msg?.let { snack.showSnackbar(it); vm.clearMessage() } }
    val route = current?.destination?.route
    fun sel(r: String) = route == r || (r == "progress" && route == "settings") || (r == "today" && route == "timer")
    fun go(r: String) = nav.navigate(r) { launchSingleTop = true; popUpTo("today") }
    val still = com.snapfast.app.ui.stillArt(settings)
    // v1.1 adaptive nav: bottom bar on phones, navigation rail on tablets / unfolded foldables.
    Scaffold(snackbarHost = { SnackbarHost(snack) }, bottomBar = {
        if (!wide) NavigationBar { tabs.forEach { t -> NavigationBarItem(selected = sel(t.route), onClick = { go(t.route) }, icon = { Icon(t.icon, null) }, label = { TabLabel(t.label) }) } }
    }) { pad ->
      Row(Modifier.padding(pad).fillMaxSize()) {
        if (wide) NavigationRail { tabs.forEach { t -> NavigationRailItem(selected = sel(t.route), onClick = { go(t.route) }, icon = { Icon(t.icon, null) }, label = { TabLabel(t.label) }) } }
        SnapMotionHost(still) {
        NavHost(nav, startDestination = "today", modifier = Modifier.weight(1f),
            enterTransition = { snapEnter(still) }, exitTransition = { snapExit(still) },
            popEnterTransition = { snapEnter(still) }, popExitTransition = { snapExit(still) }) {
            composable("today") { SharedScope(this) { TodayScreen(vm, onSnap = { nav.navigate("snap") }, openPaywall, onJourney = { nav.navigate("journey") }) } }
            composable("snap") { SharedScope(this) { SnapScreen(vm, openPaywall) } }
            composable("timer") { SharedScope(this) { TimerScreen(vm, openPaywall) } }
            composable("progress") { SharedScope(this) { ProgressScreen(vm, openPaywall, onJourney = { nav.navigate("journey") }, onSettings = { nav.navigate("settings") }) } }
            composable("journey") { SharedScope(this) { JourneyScreen(vm, openPaywall) } }
            composable("settings") { SharedScope(this) { SettingsScreen(vm, openPaywall, { editingProfile = true }, { quizOpen = true }) } }
        }
        }
      }
    }
    if (showPaywall) PaywallDialog(vm, onBuy = { onBuyPremium(it); showPaywall = false }, onDismiss = { showPaywall = false })
}

/** Debug-only start route for the screenshot run. */
internal var debugRoute: String? = null

/** Tab label, capped at 1.3x font scale so names stay on one line; icons + TalkBack still convey the tab. */
@Composable
private fun TabLabel(label: Int) {
    val d = androidx.compose.ui.platform.LocalDensity.current
    CompositionLocalProvider(androidx.compose.ui.platform.LocalDensity provides androidx.compose.ui.unit.Density(d.density, d.fontScale.coerceAtMost(1.3f))) {
        Text(stringResource(label), maxLines = 1, softWrap = false, overflow = androidx.compose.ui.text.style.TextOverflow.Ellipsis)
    }
}
