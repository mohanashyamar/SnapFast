package com.snapfast.app.ui

import android.graphics.BitmapFactory
import androidx.compose.foundation.layout.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.snapfast.app.R
import com.snapfast.app.ai.MealEstimate
import com.snapfast.app.domain.*
import kotlinx.coroutines.launch

/** Luminance of a small oriented copy of the photo for the blur / low-light / glare check (on-device only). */
internal fun photoIssues(path: String): Set<PhotoIssue> = runCatching {
    val b = com.snapfast.app.ai.MealJpeg.decodePreview(path, 256) ?: return emptySet()
    val sc = android.graphics.Bitmap.createScaledBitmap(b, 128, (128f * b.height / b.width).toInt().coerceAtLeast(3), true)
    val px = IntArray(sc.width * sc.height); sc.getPixels(px, 0, sc.width, 0, 0, sc.width, sc.height)
    val lum = IntArray(px.size) { val c = px[it]; (((c shr 16) and 255) * 299 + ((c shr 8) and 255) * 587 + (c and 255) * 114) / 1000 }
    PhotoQuality.assess(lum, sc.width, sc.height)
}.getOrDefault(emptySet())

/** v1.1 Snap result: photo check, calorie range, one-tap portion and hidden-fat questions; details folded away. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
internal fun SnapQuick(vm: MainViewModel, est: MealEstimate, photoPath: String?, onRetake: () -> Unit) {
    val gentle = com.snapfast.app.ui.theme.LocalGentle.current
    val view = LocalView.current
    val issues by produceState(emptySet<PhotoIssue>(), photoPath) {
        value = photoPath?.let { kotlinx.coroutines.withContext(kotlinx.coroutines.Dispatchers.Default) { photoIssues(it) } } ?: emptySet()
    }
    var dismissed by remember(photoPath) { mutableStateOf(false) }
    if (issues.isNotEmpty() && !dismissed) Card(colors = CardDefaults.cardColors(MaterialTheme.colorScheme.tertiaryContainer)) {
        Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            Text(stringResource(when { PhotoIssue.DARK in issues -> R.string.v11_q_dark; PhotoIssue.GLARE in issues -> R.string.v11_q_glare; else -> R.string.v11_q_blur }))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Button(onClick = onRetake, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v11_retake)) }
                TextButton(onClick = { dismissed = true }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v11_use_anyway)) }
            }
        }
    }
    // Calorie range with the estimate label (gentle mode: no numbers).
    Text(est.name, style = MaterialTheme.typography.titleLarge)
    if (!gentle) {
        val r = CalorieRanges.of(est.calories, est.confidence, est.fatAnswered)
        Text(stringResource(R.string.v11_range, r.low, r.high), style = MaterialTheme.typography.headlineSmall)
    }
    val prior = remember(est.name) { FatPriors.prior(est.name) }
    var fat by remember(photoPath, est.name) { mutableStateOf<FatAnswer?>(null) }
    var cream by remember(photoPath, est.name) { mutableStateOf(false) }
    fun apply(p: Float = est.portion) {
        // No oil is added until the user picks an answer. USUAL is not the default.
        val answer = fat ?: AddedFat.BEFORE_CHOICE
        vm.updateEstimate(est.copy(portion = p, addedFatG = AddedFat.grams(prior, answer, cream, p), fatAnswered = fat != null || cream))
    }
    Text(stringResource(R.string.v13_fat_default), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
    Text(stringResource(R.string.v11_portion_q), style = MaterialTheme.typography.titleMedium)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        listOf(PortionChip.SMALL to R.string.v11_p_small, PortionChip.USUAL to R.string.v11_p_usual, PortionChip.LARGE to R.string.v11_p_large, PortionChip.DOUBLE to R.string.v11_p_double).forEach { (pc, l) ->
            FilterChip(kotlin.math.abs(est.portion - pc.factor) < 0.01f, { view.performHapticFeedback(HapticsMap.supported(HapticsMap.SEGMENT_TICK, android.os.Build.VERSION.SDK_INT)); apply(pc.factor) },
                label = { Text(stringResource(l)) }, modifier = Modifier.heightIn(min = 48.dp))
        }
    }
    Text(stringResource(R.string.v11_fat_q), style = MaterialTheme.typography.titleMedium)
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        listOf(FatAnswer.NONE to R.string.v11_f_none, FatAnswer.LITTLE to R.string.v11_f_little, FatAnswer.LOT to R.string.v11_f_lot).forEach { (a, l) ->
            FilterChip(fat == a, { fat = a; apply() }, label = { Text(stringResource(l)) }, modifier = Modifier.heightIn(min = 48.dp))
        }
    }
    if (FatPriors.asksCream(est.name)) SwitchRow(stringResource(R.string.v11_cream_q), cream) { cream = it; apply() }
    var details by remember { mutableStateOf(false) }
    TextButton(onClick = { details = !details }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(if (details) R.string.v11_hide else R.string.v11_edit_details)) }
    if (details) EstimatePanel(vm, est)
}

/** v1.1 optional account card (top of Settings). Hidden when Firebase isn't configured. The app works fully signed out. */
@Composable
internal fun AccountCard(vm: MainViewModel?) {
    if (!com.snapfast.app.security.Account.available) return
    val ctx = androidx.compose.ui.platform.LocalContext.current
    val scope = rememberCoroutineScope()
    var email by remember { mutableStateOf(com.snapfast.app.security.Account.email(ctx)) }
    var err by remember { mutableStateOf<String?>(null) }
    val errText = stringResource(R.string.v11_sign_in_error)
    fun run(block: suspend () -> Unit) = scope.launch {
        err = null
        runCatching { block() }.onFailure { err = errText }
        email = com.snapfast.app.security.Account.email(ctx)
    }
    SectionCard(stringResource(R.string.v11_account)) {
        if (email == null) {
            Text(stringResource(R.string.v11_account_why))
            if (com.snapfast.app.security.Account.googleAvailable)
                PillButton(stringResource(R.string.v11_google), { run { com.snapfast.app.security.Account.signInGoogle(ctx) } }, Modifier.fillMaxWidth().heightIn(min = 56.dp))
            val act = ctx as? android.app.Activity
            if (com.snapfast.app.security.Account.microsoftAvailable && act != null)
                OutlinedButton(onClick = { run { com.snapfast.app.security.Account.signInProvider(act, "microsoft.com") } }, Modifier.fillMaxWidth().heightIn(min = 56.dp)) { Text(stringResource(R.string.v11_microsoft)) }
            if (com.snapfast.app.security.Account.appleAvailable && act != null)
                OutlinedButton(onClick = { run { com.snapfast.app.security.Account.signInProvider(act, "apple.com") } }, Modifier.fillMaxWidth().heightIn(min = 56.dp)) { Text(stringResource(R.string.v11_apple)) }
            var mail by remember { mutableStateOf("") }; var pw by remember { mutableStateOf("") }
            OutlinedTextField(mail, { mail = it }, label = { Text(stringResource(R.string.v11_email)) }, singleLine = true, modifier = Modifier.fillMaxWidth(),
                keyboardOptions = androidx.compose.foundation.text.KeyboardOptions(keyboardType = androidx.compose.ui.text.input.KeyboardType.Email))
            OutlinedTextField(pw, { pw = it }, label = { Text(stringResource(R.string.v11_password)) }, singleLine = true, modifier = Modifier.fillMaxWidth(),
                visualTransformation = androidx.compose.ui.text.input.PasswordVisualTransformation(),
                keyboardOptions = androidx.compose.foundation.text.KeyboardOptions(keyboardType = androidx.compose.ui.text.input.KeyboardType.Password))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Button(onClick = { run { com.snapfast.app.security.Account.signInEmail(ctx, mail, pw) } }, enabled = "@" in mail && pw.length >= 8, modifier = Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v11_email_go)) }
                TextButton(onClick = { run { com.snapfast.app.security.Account.resetPassword(ctx, mail) } }, enabled = "@" in mail, modifier = Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v11_forgot)) }
            }
        } else {
            Text(stringResource(R.string.v11_signed_in_as, email!!.ifBlank { "—" }))
            var phrase by remember { mutableStateOf("") }
            OutlinedTextField(phrase, { phrase = it }, label = { Text(stringResource(R.string.v11_passphrase)) }, singleLine = true, modifier = Modifier.fillMaxWidth(),
                visualTransformation = androidx.compose.ui.text.input.PasswordVisualTransformation())
            Text(stringResource(R.string.v11_passphrase_note), style = MaterialTheme.typography.bodySmall)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                Button(onClick = { vm?.cloudBackup(phrase.toCharArray()) }, enabled = vm != null && phrase.length >= 8, modifier = Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v11_cloud_save)) }
                OutlinedButton(onClick = { vm?.cloudRestore(phrase.toCharArray()) }, enabled = vm != null && phrase.length >= 8, modifier = Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v11_cloud_restore)) }
            }
            TextButton(onClick = { run { com.snapfast.app.security.Account.signOut(ctx) } }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v11_sign_out)) }
            var confirm by remember { mutableStateOf(false) }
            TextButton(onClick = { confirm = true }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v11_delete_account), color = MaterialTheme.colorScheme.error) }
            if (confirm) AlertDialog(onDismissRequest = { confirm = false }, text = { Text(stringResource(R.string.v11_delete_confirm)) },
                confirmButton = { TextButton({ confirm = false; run { com.snapfast.app.security.Account.deleteAccount(ctx) } }) { Text(stringResource(R.string.delete)) } },
                dismissButton = { TextButton({ confirm = false }) { Text(stringResource(R.string.s_cancel)) } })
        }
        err?.let { Text(it, color = MaterialTheme.colorScheme.error) }
        Text(stringResource(R.string.v11_account_privacy), style = MaterialTheme.typography.bodySmall)
    }
}
