package com.snapfast.app.ui

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.snapfast.app.R
import com.snapfast.app.billing.BASE_PLAN_YEARLY
import com.snapfast.app.billing.PREMIUM_SUB_ID
import com.snapfast.app.billing.Plan
import com.snapfast.app.data.Settings
import com.snapfast.app.domain.Disclosure
import com.snapfast.app.domain.EdSafeguard
import com.snapfast.app.domain.Pricing
import com.snapfast.app.domain.Trust
import java.util.Locale

// ---------- Price transparency ----------
/** Yearly price from Play when loaded; otherwise the regional tier (debug/offline). */
internal fun yearlyPriceLabel(plans: List<Plan>): String =
    plans.firstOrNull { it.basePlanId == BASE_PLAN_YEARLY }?.price ?: ("US$" + Pricing.tierFor(Locale.getDefault().country).yearlyUsd)

/** Price, period and trial end date. Always placed directly above a purchase button. */
@Composable
internal fun PriceFactsBox(plan: Plan?) {
    val c = MaterialTheme.colorScheme
    Surface(shape = RoundedCornerShape(20.dp), color = c.surfaceContainerHigh, modifier = Modifier.fillMaxWidth()) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(stringResource(R.string.tp_title), style = MaterialTheme.typography.titleSmall)
            if (plan != null) {
                val period = stringResource(if (plan.basePlanId == BASE_PLAN_YEARLY) R.string.per_year else R.string.per_month)
                val f = Trust.facts(plan.price, plan.basePlanId == BASE_PLAN_YEARLY, plan.hasTrial, System.currentTimeMillis())
                Text(if (f.hasTrial) stringResource(R.string.tp_trial, Trust.dateLabel(f.trialEndMs!!), f.price, period)
                     else stringResource(R.string.tp_no_trial, f.price, period), style = MaterialTheme.typography.bodyMedium)
            }
            Text(stringResource(R.string.tp_cancel), style = MaterialTheme.typography.bodySmall, color = c.onSurfaceVariant)
            Text(stringResource(R.string.tp_free), style = MaterialTheme.typography.bodySmall, color = c.onSurfaceVariant)
        }
    }
}

/** Welcome screen: free core, optional Premium with its price. */
@Composable
internal fun WelcomePriceNote(yearly: String) {
    Row(verticalAlignment = Alignment.CenterVertically) {
        Icon(Icons.Outlined.Sell, null, tint = MaterialTheme.colorScheme.primary); Spacer(Modifier.width(10.dp))
        Text(stringResource(R.string.tp_welcome, yearly), style = MaterialTheme.typography.bodyMedium)
    }
}

/** Quiz result: price facts shown before the paywall can be opened. */
@Composable
internal fun QuizPremiumCard(vm: MainViewModel, onCompare: () -> Unit) {
    val plans by vm.billing.plans.collectAsStateWithLifecycle()
    Text(stringResource(R.string.tp_quiz_t), style = MaterialTheme.typography.titleSmall)
    PriceFactsBox(plans.firstOrNull { it.basePlanId == BASE_PLAN_YEARLY } ?: plans.firstOrNull())
    OutlinedButton(onClick = onCompare, Modifier.fillMaxWidth().heightIn(min = 48.dp)) { Text(stringResource(R.string.tp_compare)) }
}

// ---------- One-tap cancel + trial reminder ----------
internal fun openUrl(ctx: android.content.Context, url: String) {
    runCatching { ctx.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
}

@Composable
internal fun SubscriptionControls(vm: MainViewModel, s: Settings) {
    val ctx = LocalContext.current
    if (s.trialEndMs > System.currentTimeMillis()) Text(stringResource(R.string.tr_ends, Trust.dateLabel(s.trialEndMs)), style = MaterialTheme.typography.bodyMedium)
    OutlinedButton(onClick = { openUrl(ctx, Trust.manageUrl(ctx.packageName, PREMIUM_SUB_ID)) }, Modifier.heightIn(min = 48.dp)) {
        Icon(Icons.Outlined.OpenInNew, null, Modifier.size(18.dp)); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.mc_manage))
    }
    SwitchRow(stringResource(R.string.tr_switch), s.trialReminderOn) { on ->
        vm.updateSettings { it.copy(trialReminderOn = on) }; com.snapfast.app.reminders.TrialReminder.schedule(ctx)
    }
}

// ---------- Eating-disorder safeguards ----------
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun EdQuestion(answer: String, onAnswer: (String) -> Unit) {
    Text(stringResource(R.string.ed_q), style = MaterialTheme.typography.titleMedium)
    Text(stringResource(R.string.ed_q_sub), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        listOf("yes" to R.string.ed_yes, "unsure" to R.string.ed_unsure, "no" to R.string.ed_no).forEach { (id, l) ->
            FilterChip(answer == id, { onAnswer(if (answer == id) "" else id) }, label = { Text(stringResource(l)) }, modifier = Modifier.heightIn(min = 48.dp))
        }
    }
    if (EdSafeguard.isOn(answer)) { DoctorNoteText(stringResource(R.string.ed_on, EdSafeguard.CAP_HOURS)); Helplines() }
}

@Composable
internal fun Helplines() {
    val ctx = LocalContext.current
    val list = remember { EdSafeguard.helplinesFor(Locale.getDefault().country) }
    Text(stringResource(R.string.ed_help_t), style = MaterialTheme.typography.titleSmall)
    list.forEach { h ->
        TextButton(onClick = { openUrl(ctx, h.phone?.let { "tel:" + it.filter { ch -> ch.isDigit() || ch == '+' } } ?: h.url) }, Modifier.heightIn(min = 48.dp)) {
            Icon(if (h.phone != null) Icons.Outlined.Call else Icons.Outlined.Language, null, Modifier.size(18.dp)); Spacer(Modifier.width(8.dp))
            Text(h.name + (h.phone?.let { "  $it" } ?: ""))
        }
    }
    Text(stringResource(R.string.ed_help_none), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
}

@Composable
internal fun EdSettings(vm: MainViewModel, s: Settings) {
    SectionCard(stringResource(R.string.ed_settings_t)) { EdQuestion(s.edAnswer) { vm.setEdAnswer(it) } }
}

// ---------- Privacy screen ----------
@Composable
internal fun PrivacyDisclosureDialog(vm: MainViewModel, s: Settings, onClose: () -> Unit) {
    val geminiOn = s.analyzer == "gemini" && (vm.geminiConfigured || vm.cloudConfigured)
    val grokOn = s.analyzer != "gemini" && s.analyzer != "on_device" && vm.cloudConfigured
    val items = Disclosure.items(geminiOn, grokOn, com.snapfast.app.security.FirebaseGate.configured)
    AlertDialog(onDismissRequest = onClose, confirmButton = { TextButton(onClose) { Text(stringResource(R.string.s_cancel)) } },
        icon = { Icon(Icons.Outlined.Shield, null) },
        title = { Text(stringResource(R.string.pv_title)) },
        text = { Column(Modifier.verticalScrollSafe(), verticalArrangement = Arrangement.spacedBy(10.dp)) {
            Text(stringResource(R.string.pv_intro))
            items.forEach { (it, active) ->
                Column {
                    Text(stringResource(when (it) { Disclosure.Item.GEMINI -> R.string.pv_gemini; Disclosure.Item.CLOUD_NUTRITION -> R.string.pv_cloud
                        Disclosure.Item.PLAY_BILLING -> R.string.pv_billing; Disclosure.Item.APP_CHECK -> R.string.pv_appcheck; Disclosure.Item.CRASH_LOGS -> R.string.pv_crash }),
                        style = MaterialTheme.typography.bodyMedium)
                    Text(stringResource(if (active) R.string.pv_on else R.string.pv_off), style = MaterialTheme.typography.labelMedium,
                        color = if (active) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.onSurfaceVariant)
                }
            }
        } })
}

@Composable
private fun Modifier.verticalScrollSafe() = this.then(Modifier.verticalScroll(androidx.compose.foundation.rememberScrollState()))
