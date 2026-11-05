package com.snapfast.app.ui

import androidx.annotation.DrawableRes
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.snapfast.app.R

/** v1.3 bundled photos (Pexels licence, see docs/CREDITS.md). Decorative only: no content description. */
object Photos {
    val onboarding = listOf(R.drawable.photo_sunrise, R.drawable.photo_leaves, R.drawable.photo_sprout)
    val meals = R.drawable.photo_berries
    val fasts = R.drawable.photo_lemon_water
    val recent = R.drawable.photo_oats
    val fastDone = R.drawable.photo_dew
}

/**
 * Rounded photo with a bottom scrim. Text drawn on the scrim should be white: a 0.62 black scrim keeps
 * white text above 4.5:1 even on a pure white photo region ((1.05)/(0.38*1+0.05) ≈ 5.3 worst case on bright areas).
 */
@Composable
fun PhotoHero(@DrawableRes res: Int, height: Dp, modifier: Modifier = Modifier, scrim: Float = 0.62f, content: @Composable BoxScope.() -> Unit = {}) {
    Box(modifier.fillMaxWidth().height(height).clip(RoundedCornerShape(32.dp))) {
        Image(painterResource(res), null, Modifier.matchParentSize(), contentScale = ContentScale.Crop)
        Box(Modifier.matchParentSize().background(Brush.verticalGradient(0f to Color.Transparent, 0.45f to Color.Black.copy(alpha = scrim * 0.6f), 1f to Color.Black.copy(alpha = scrim))))
        content()
    }
}
