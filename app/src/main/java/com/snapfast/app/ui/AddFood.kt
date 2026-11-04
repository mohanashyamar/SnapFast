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

    val est = scan.estimate
    if (est != null || scan.analyzing) {
        // v0.4: full-bleed photo with the estimate in a bottom sheet.
        Box(Modifier.fillMaxSize().background(MaterialTheme.colorScheme.surfaceContainerHighest)) {
            scan.photoPath?.let { p ->
                val bmp = remember(p) { BitmapFactory.decodeFile(p, BitmapFactory.Options().apply { inSampleSize = 4 })?.asImageBitmap() }
                bmp?.let { Image(it, stringResource(R.string.meal_photo), Modifier.fillMaxWidth().fillMaxHeight(0.55f), contentScale = ContentScale.Crop) }
            }
            Surface(Modifier.align(Alignment.BottomCenter).fillMaxWidth().fillMaxHeight(if (scan.photoPath != null) 0.62f else 1f),
                shape = androidx.compose.foundation.shape.RoundedCornerShape(topStart = 32.dp, topEnd = 32.dp),
                color = MaterialTheme.colorScheme.surfaceContainerLow, shadowElevation = 6.dp) {
                Column(Modifier.verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 12.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Box(Modifier.align(Alignment.CenterHorizontally).size(width = 36.dp, height = 4.dp)
                        .background(MaterialTheme.colorScheme.outlineVariant, androidx.compose.foundation.shape.CircleShape))
                    if (scan.analyzing || est == null) {
                        Row(verticalAlignment = Alignment.CenterVertically) { CircularProgressIndicator(); Spacer(Modifier.width(12.dp)); Text(stringResource(R.string.estimating)) }
                    } else {
                        SnapQuick(vm, est, scan.photoPath, onRetake = { vm.discardScan(); capture(false) })
                        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                            AssistChip(onClick = {}, leadingIcon = { Icon(if (scan.fitsWindow) Icons.Filled.CheckCircle else Icons.Filled.Warning, null) }, label = { Text(stringResource(if (scan.fitsWindow) R.string.fits_window else R.string.outside_window)) })
                            if (!com.snapfast.app.ui.theme.LocalGentle.current)
                                AssistChip(onClick = {}, leadingIcon = { Icon(if (scan.fitsCalories) Icons.Filled.CheckCircle else Icons.Filled.Warning, null) }, label = { Text(stringResource(if (scan.fitsCalories) R.string.fits_kcal else R.string.exceeds_kcal)) })
                        }
                        Text(stringResource(R.string.estimates_disclaimer), style = MaterialTheme.typography.bodySmall)
                        PillButton(stringResource(R.string.save_meal), { vm.saveScan(); hint = "" }, Modifier.fillMaxWidth())
                        OutlinedButton(onClick = { vm.discardScan() }, Modifier.fillMaxWidth().heightIn(min = 48.dp), shape = androidx.compose.foundation.shape.CircleShape) { Text(stringResource(R.string.discard)) }
                    }
                }
            }
        }
        return
    }
    Column(Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(horizontal = 20.dp, vertical = 24.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(stringResource(R.string.add_food), style = MaterialTheme.typography.headlineLarge)
        val tabs = listOf(R.string.tab_photo to Icons.Filled.CameraAlt, R.string.tab_barcode to Icons.Filled.QrCodeScanner,
            R.string.tab_search to Icons.Filled.Search, R.string.tab_my_foods to Icons.Filled.Star, R.string.tab_recent to Icons.Filled.History)
        ScrollableTabRow(tab, edgePadding = 0.dp) { tabs.forEachIndexed { i, (l, ic) -> Tab(tab == i, { tab = i }, text = { Text(stringResource(l), maxLines = 1) }, icon = { Icon(ic, null) }) } }
        if (busy) LinearProgressIndicator(Modifier.fillMaxWidth())
        when (tab) {
            0 -> {
                if (!s.premium) Text(stringResource(R.string.free_scans, used, FREE_SCANS_PER_DAY))
                OutlinedTextField(hint, { hint = it }, label = { Text(stringResource(R.string.hint_label)) }, modifier = Modifier.fillMaxWidth())
                PillButton(stringResource(R.string.open_camera), { if (!vm.canScan()) openPaywall() else capture(false) }, Modifier.fillMaxWidth(),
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
                if (recent.isEmpty()) EmptyState(Illo.PLATE, stringResource(R.string.empty_meals_title), stringResource(R.string.no_recent))
                recent.forEach { m -> MealRow(m, onRelog = { vm.relog(m) }) }
            }
        }
    }
}

private fun cuisineLabel(c: String) = when (c) {
    "gulf" -> R.string.cuisine_gulf; "us" -> R.string.cuisine_us; "uk" -> R.string.cuisine_uk; "de" -> R.string.cuisine_de
    "fr" -> R.string.cuisine_fr; "es" -> R.string.cuisine_es; "br" -> R.string.cuisine_br; "mx" -> R.string.cuisine_mx
    "tr" -> R.string.cuisine_tr; "id" -> R.string.cuisine_id; "in_n" -> R.string.cuisine_in_n; "in_s" -> R.string.cuisine_in_s
    else -> R.string.cuisine_jp
}
