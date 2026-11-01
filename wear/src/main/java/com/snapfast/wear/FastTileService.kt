package com.snapfast.wear

import androidx.wear.protolayout.ColorBuilders.argb
import androidx.wear.protolayout.DimensionBuilders.expand
import androidx.wear.protolayout.LayoutElementBuilders
import androidx.wear.protolayout.ResourceBuilders
import androidx.wear.protolayout.TimelineBuilders
import androidx.wear.protolayout.material.CircularProgressIndicator
import androidx.wear.protolayout.material.Colors
import androidx.wear.protolayout.material.ProgressIndicatorColors
import androidx.wear.protolayout.material.Text
import androidx.wear.protolayout.material.Typography
import androidx.wear.protolayout.material.layouts.EdgeContentLayout
import androidx.wear.tiles.RequestBuilders
import androidx.wear.tiles.TileBuilders
import androidx.wear.tiles.TileService
import com.google.common.util.concurrent.Futures
import com.google.common.util.concurrent.ListenableFuture

/** Tile: a progress ring with the time left in the current fast or eating window. Refreshes every 5 minutes. */
class FastTileService : TileService() {
    private val green = 0xFF9FD8BE.toInt()

    override fun onTileRequest(req: RequestBuilders.TileRequest): ListenableFuture<TileBuilders.Tile> {
        val st = FastState.load(this)
        val v = st?.progress(System.currentTimeMillis())
        val title = when { v == null -> getString(R.string.app_name); v.fasting -> getString(R.string.fasting); else -> getString(R.string.eating) }
        val big = when { v == null -> "--"; v.remainingMin == 0L -> getString(R.string.done); else -> FastState.fmt(v.remainingMin) }
        val small = if (v == null) getString(R.string.no_data) else getString(R.string.left, "")
        val dp = req.deviceConfiguration
        val layout = EdgeContentLayout.Builder(dp)
            .setEdgeContent(CircularProgressIndicator.Builder().setProgress(v?.fraction ?: 0f)
                .setCircularProgressIndicatorColors(ProgressIndicatorColors(argb(green), argb(0x33FFFFFF))).build())
            .setPrimaryLabelTextContent(Text.Builder(this, title).setTypography(Typography.TYPOGRAPHY_CAPTION1).setColor(argb(green)).build())
            .setContent(Text.Builder(this, big).setTypography(Typography.TYPOGRAPHY_DISPLAY2).setColor(argb(Colors.DEFAULT.onSurface)).build())
            .setSecondaryLabelTextContent(Text.Builder(this, small.trim()).setTypography(Typography.TYPOGRAPHY_CAPTION2).setColor(argb(Colors.DEFAULT.onSurface)).build())
            .build()
        val tile = TileBuilders.Tile.Builder().setResourcesVersion("1").setFreshnessIntervalMillis(5 * 60_000L)
            .setTileTimeline(TimelineBuilders.Timeline.fromLayoutElement(
                LayoutElementBuilders.Box.Builder().setWidth(expand()).setHeight(expand()).addContent(layout).build()))
            .build()
        return Futures.immediateFuture(tile)
    }

    override fun onTileResourcesRequest(req: RequestBuilders.ResourcesRequest): ListenableFuture<ResourceBuilders.Resources> =
        Futures.immediateFuture(ResourceBuilders.Resources.Builder().setVersion("1").build())
}
