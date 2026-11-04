package com.snapfast.app.ui

import androidx.compose.animation.*
import androidx.compose.animation.core.CubicBezierEasing
import androidx.compose.animation.core.tween
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.foundation.layout.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.foundation.selection.toggleable
import androidx.compose.ui.unit.dp
import com.snapfast.app.R

/** v1.1 motion tokens (M3 emphasized easing, medium durations). All become instant when Calm visuals / Remove animations is on. */
object SnapMotion {
    val Emphasized = CubicBezierEasing(0.2f, 0f, 0f, 1f)
    val EmphasizedDecel = CubicBezierEasing(0.05f, 0.7f, 0.1f, 1f)
    val EmphasizedAccel = CubicBezierEasing(0.3f, 0f, 0.8f, 0.15f)
    const val MEDIUM = 400; const val SHORT = 200
}
internal fun snapEnter(still: Boolean): EnterTransition = if (still) EnterTransition.None else fadeIn(tween(SnapMotion.MEDIUM, easing = SnapMotion.EmphasizedDecel))
internal fun snapExit(still: Boolean): ExitTransition = if (still) ExitTransition.None else fadeOut(tween(SnapMotion.SHORT, easing = SnapMotion.EmphasizedAccel))

@OptIn(ExperimentalSharedTransitionApi::class)
private val LocalShared = staticCompositionLocalOf<SharedTransitionScope?> { null }
private val LocalAnimScope = compositionLocalOf<AnimatedVisibilityScope?> { null }
private val LocalStill = staticCompositionLocalOf { false }

/** Wraps the NavHost so screens can share elements (e.g. Today's fasting ring morphs into the Timer ring). */
@OptIn(ExperimentalSharedTransitionApi::class)
@Composable
internal fun SnapMotionHost(still: Boolean, content: @Composable () -> Unit) {
    if (still) { CompositionLocalProvider(LocalStill provides true) { content() }; return }
    SharedTransitionLayout { CompositionLocalProvider(LocalShared provides this) { content() } }
}

@Composable
internal fun SharedScope(scope: AnimatedVisibilityScope, content: @Composable () -> Unit) =
    CompositionLocalProvider(LocalAnimScope provides scope) { content() }

/** Shared-bounds element; no-op when animations are removed or outside a nav destination. */
@OptIn(ExperimentalSharedTransitionApi::class)
@Composable
internal fun Modifier.sharedHero(key: String): Modifier {
    val s = LocalShared.current ?: return this
    val a = LocalAnimScope.current ?: return this
    if (LocalStill.current) return this
    return with(s) { this@sharedHero.sharedBounds(rememberSharedContentState(key), a,
        boundsTransform = { _, _ -> tween(SnapMotion.MEDIUM, easing = SnapMotion.Emphasized) }) }
}

/** Stateless "Match my phone" toggle (Material You). Off by default; faith season themes keep their palette. */
@Composable
internal fun MatchPhoneSwitch(on: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth().heightIn(min = 48.dp).toggleable(on, role = Role.Switch, onValueChange = onChange),
        verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text(stringResource(R.string.v11_match_phone))
            Text(stringResource(R.string.v11_match_phone_note), style = androidx.compose.material3.MaterialTheme.typography.bodySmall)
        }
        Switch(on, null)
    }
}
