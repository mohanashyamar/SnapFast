package com.snapfast.app.ui

import android.graphics.BitmapFactory
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.foundation.horizontalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.core.content.FileProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.snapfast.app.R
import com.snapfast.app.billing.FREE_SCANS_PER_DAY
import java.io.File

/** "Add food": photo AI estimate, barcode, search, or re-log a recent meal. */
@Composable
fun SnapScreen(vm: MainViewModel, openPaywall: () -> Unit) {
    val ctx = LocalContext.current
    val s by vm.settings.collectAsStateWithLifecycle()
    val scan by vm.scan.collectAsStateWithLifecycle()
    val used by vm.scansToday.collectAsStateWithLifecycle()
    val busy by vm.busy.collectAsStateWithLifecycle()
    var tab by rememberSaveable { mutableIntStateOf(0) }
    var pending by remember { mutableStateOf<File?>(null) }
    var barcodeMode by remember { mutableStateOf(false) }
    var hint by remember { mutableStateOf("") }
    val launcher = rememberLauncherForActivityResult(ActivityResultContracts.TakePicture()) { ok ->
        val f = pending
        if (ok && f != null) {
            val uri = FileProvider.getUriForFile(ctx, "${ctx.packageName}.fileprovider", f)
            if (barcodeMode) vm.onBarcodePhoto(uri, f.absolutePath) else vm.onPhotoTaken(uri, f.absolutePath, hint)
        } else f?.delete()
    }
    fun capture(barcode: Boolean) {
        barcodeMode = barcode
        val f = vm.newPhotoFile(); pending = f
        launcher.launch(FileProvider.getUriForFile(ctx, "${ctx.packageName}.fileprovider", f))
    }

    val gallery = rememberLauncherForActivityResult(ActivityResultContracts.PickVisualMedia()) { uri ->
        if (uri != null) runCatching {
            val f = vm.newPhotoFile(); ctx.contentResolver.openInputStream(uri)?.use { i -> f.outputStream().use { i.copyTo(it) } }
            vm.onPhotoTaken(FileProvider.getUriForFile(ctx, "${ctx.packageName}.fileprovider", f), f.absolutePath, hint)
        }
    }
    var typing by rememberSaveable { mutableStateOf(false) }
    var askConsent by remember { mutableStateOf(false) }
    var afterConsent by remember { mutableStateOf<(() -> Unit)?>(null) }
    fun gateMealPhoto(go: () -> Unit) {
        if (!vm.canScan()) { openPaywall(); return }
        if (com.snapfast.app.ai.VisionConsent.needed(s.analyzer, s.visionConsent)) {
            afterConsent = go
            askConsent = true
        } else go()
    }
    fun agreeConsent() {
        vm.updateSettings { it.copy(visionConsent = true) }
        askConsent = false
        val go = afterConsent
        afterConsent = null
        go?.invoke()
    }
    val est = scan.estimate
    if (scan.qualityHold.isNotEmpty() && est == null && !scan.analyzing) {
        QualityHold(scan.photoPath, scan.qualityHold, onRetake = { vm.discardScan(); capture(false) }, onProceed = { vm.proceedAfterQuality() })
        return
    }
    if (est != null || scan.analyzing) {
        MealResultV12(vm, est, scan.photoPath, scan.analyzing, scan.fitsWindow, onRetake = { vm.discardScan(); capture(false) },
            onSave = { vm.saveScan(); hint = "" }, onDiscard = { vm.discardScan() },
            onManual = { vm.discardScan(); tab = 2; typing = true },
            onBarcode = { vm.discardScan(); tab = 1; typing = true },
            onPremium = openPaywall)
        return
    }
    if (!typing) {
        Box(Modifier.fillMaxSize()) {
            SnapCaptureV12(if (s.premium) null else stringResource(R.string.free_scans, used, FREE_SCANS_PER_DAY),
                hint, { hint = it },
                onShutter = { gateMealPhoto { capture(false) } },
                onGallery = { gateMealPhoto { gallery.launch(androidx.activity.result.PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)) } },
                onBarcode = { capture(true) }) {
                TextButton(onClick = { typing = true }, Modifier.fillMaxWidth().heightIn(min = 48.dp)) { Text(stringResource(R.string.v12_search_instead), color = com.snapfast.app.ui.theme.Cream) }
            }
            if (askConsent) VisionConsentDialog(s.analyzer == "gemini", { agreeConsent() }) { askConsent = false; afterConsent = null }
        }
        return
    }
    Box(Modifier.fillMaxSize()) {
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        TextButton(onClick = { typing = false }, Modifier.heightIn(min = 48.dp)) { Text(stringResource(R.string.v12_back_camera)) }
        Text(stringResource(R.string.add_food), style = MaterialTheme.typography.headlineLarge)
        val tabs = listOf(R.string.tab_photo to Icons.Filled.CameraAlt, R.string.tab_barcode to Icons.Filled.QrCodeScanner,
            R.string.tab_search to Icons.Filled.Search, R.string.tab_my_foods to Icons.Filled.Star, R.string.tab_recent to Icons.Filled.History)
        ScrollableTabRow(tab, edgePadding = 0.dp) { tabs.forEachIndexed { i, (l, ic) -> Tab(tab == i, { tab = i }, text = { Text(stringResource(l), maxLines = 1) }, icon = { Icon(ic, null) }) } }
        if (busy) LinearProgressIndicator(Modifier.fillMaxWidth())
        when (tab) {
            0 -> {
                if (!s.premium) Text(stringResource(R.string.free_scans, used, FREE_SCANS_PER_DAY))
                OutlinedTextField(hint, { hint = it }, label = { Text(stringResource(R.string.hint_label)) }, modifier = Modifier.fillMaxWidth())
                PillButton(stringResource(R.string.open_camera), { gateMealPhoto { capture(false) } }, Modifier.fillMaxWidth(),
                    icon = { Icon(Icons.Filled.CameraAlt, null) })
                Text(stringResource(R.string.photo_privacy), style = MaterialTheme.typography.bodySmall)
            }
            1 -> {
                var code by rememberSaveable { mutableStateOf("") }
                Button(onClick = { capture(true) }, Modifier.fillMaxWidth()) {
                    Icon(Icons.Filled.QrCodeScanner, null); Spacer(Modifier.width(8.dp)); Text(stringResource(R.string.scan_barcode))
                }
                OutlinedTextField(code, { code = it.filter(Char::isDigit) }, label = { Text(stringResource(R.string.barcode_number)) },
                    singleLine = true, keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Number), modifier = Modifier.fillMaxWidth())
                OutlinedButton(onClick = { vm.lookupBarcode(code) }, enabled = code.length >= 6) { Text(stringResource(R.string.look_up)) }
                Text(stringResource(R.string.off_note), style = MaterialTheme.typography.bodySmall)
            }
            2 -> {
                var q by rememberSaveable { mutableStateOf("") }
                val products by vm.products.collectAsStateWithLifecycle()
                OutlinedTextField(q, { q = it }, label = { Text(stringResource(R.string.search_food)) }, singleLine = true,
                    leadingIcon = { Icon(Icons.Filled.Search, null) }, modifier = Modifier.fillMaxWidth())
                val ap by vm.appearance.state.collectAsStateWithLifecycle()
                val cuisine = vm.cuisineFor(ap.cuisine)
                Row(Modifier.fillMaxWidth().horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    FilterChip(cuisine == null, { vm.setCuisine(null) }, label = { Text(stringResource(R.string.cuisine_all)) })
                    com.snapfast.app.domain.CuisineDb.CUISINES.forEach { c ->
                        FilterChip(cuisine == c, { vm.setCuisine(c) }, label = { Text(stringResource(cuisineLabel(c))) })
                    }
                }
                val local = vm.localSearch(q, cuisine)
                if (local.isNotEmpty()) Text(stringResource(R.string.typical_servings), style = MaterialTheme.typography.titleSmall)
                local.forEach { f ->
                    ListItem(headlineContent = { Text(f.name) }, supportingContent = { if (!com.snapfast.app.ui.theme.LocalGentle.current) Text(stringResource(R.string.food_serving, f.grams, f.kcal) + if (f.approx) " · ≈" else "") },
                        modifier = Modifier.fillMaxWidth(), trailingContent = { IconButton(onClick = { vm.showFood(f) }) { Icon(Icons.Filled.Add, stringResource(R.string.add) + " " + f.name) } })
                }
                OutlinedButton(onClick = { vm.onlineSearch(q) }, enabled = q.length >= 2) { Text(stringResource(R.string.search_online)) }
                products.forEach { p ->
                    ListItem(headlineContent = { Text(p.name + (p.brand?.let { " · $it" } ?: "")) },
                        supportingContent = { if (!com.snapfast.app.ui.theme.LocalGentle.current) Text(stringResource(R.string.off_per100, p.kcal100.toInt()) + (p.servingG?.let { " · " + stringResource(R.string.off_serving, it.toInt()) } ?: "")) },
                        trailingContent = { IconButton(onClick = { vm.showProduct(p) }) { Icon(Icons.Filled.Add, stringResource(R.string.add) + " " + p.name) } })
                }
            }
            3 -> MyFoodsTab(vm)
            else -> {
                val meals by vm.meals.collectAsStateWithLifecycle()
                val recent = vm.recentDistinct(meals)
                if (recent.isEmpty()) EmptyState(Illo.PLATE, stringResource(R.string.empty_meals_title), stringResource(R.string.no_recent), Photos.recent)
                recent.forEach { m -> MealRow(m, onRelog = { vm.relog(m) }) }
            }
        }
    }
        if (askConsent) VisionConsentDialog(s.analyzer == "gemini", { agreeConsent() }) { askConsent = false; afterConsent = null }
    }
}

@Composable
private fun QualityHold(path: String?, issues: Set<com.snapfast.app.domain.PhotoIssue>, onRetake: () -> Unit, onProceed: () -> Unit) {
    val bmp = androidx.compose.runtime.remember(path) { path?.let { runCatching { com.snapfast.app.ai.MealJpeg.decodePreview(it, 512)?.asImageBitmap() }.getOrNull() } }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(stringResource(R.string.v13_quality_title), style = MaterialTheme.typography.headlineSmall)
        Text(stringResource(when {
            com.snapfast.app.domain.PhotoIssue.DARK in issues -> R.string.v11_q_dark
            com.snapfast.app.domain.PhotoIssue.GLARE in issues -> R.string.v11_q_glare
            else -> R.string.v11_q_blur
        }))
        if (bmp != null) Image(bmp, stringResource(R.string.meal_photo), Modifier.fillMaxWidth().height(240.dp), contentScale = ContentScale.Crop)
        Button(onRetake, Modifier.fillMaxWidth().heightIn(min = 56.dp)) { Text(stringResource(R.string.v11_retake)) }
        TextButton(onProceed, Modifier.fillMaxWidth().heightIn(min = 48.dp)) { Text(stringResource(R.string.v13_quality_proceed)) }
    }
}

@Composable
private fun VisionConsentDialog(gemini: Boolean, onAgree: () -> Unit, onDecline: () -> Unit) {
    AlertDialog(
        onDismissRequest = onDecline,
        title = { Text(stringResource(R.string.vision_consent_title)) },
        text = { Text(stringResource(if (gemini) R.string.vision_consent_gemini else R.string.vision_consent_body)) },
        confirmButton = { TextButton(onAgree) { Text(stringResource(R.string.vision_consent_agree)) } },
        dismissButton = { TextButton(onDecline) { Text(stringResource(R.string.vision_consent_no)) } },
    )
}

private fun cuisineLabel(c: String) = when (c) {
    "gulf" -> R.string.cuisine_gulf; "us" -> R.string.cuisine_us; "uk" -> R.string.cuisine_uk; "de" -> R.string.cuisine_de
    "fr" -> R.string.cuisine_fr; "es" -> R.string.cuisine_es; "br" -> R.string.cuisine_br; "mx" -> R.string.cuisine_mx
    "tr" -> R.string.cuisine_tr; "id" -> R.string.cuisine_id; "in_n" -> R.string.cuisine_in_n; "in_s" -> R.string.cuisine_in_s
    else -> R.string.cuisine_jp
}
