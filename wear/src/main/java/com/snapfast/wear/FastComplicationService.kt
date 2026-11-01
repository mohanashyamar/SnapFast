package com.snapfast.wear

import androidx.wear.watchface.complications.data.*
import androidx.wear.watchface.complications.datasource.ComplicationRequest
import androidx.wear.watchface.complications.datasource.SuspendingComplicationDataSourceService

/** Watch-face complication: ranged value (progress) or short text (time left). */
class FastComplicationService : SuspendingComplicationDataSourceService() {
    override fun getPreviewData(type: ComplicationType): ComplicationData? = build(type, FastState.View(true, 0.6f, 6 * 60 + 24))

    override suspend fun onComplicationRequest(request: ComplicationRequest): ComplicationData? {
        val v = FastState.load(this)?.progress(System.currentTimeMillis()) ?: return NoDataComplicationData()
        return build(request.complicationType, v)
    }

    private fun build(type: ComplicationType, v: FastState.View): ComplicationData? {
        val text = PlainComplicationText.Builder(FastState.fmt(v.remainingMin)).build()
        val desc = PlainComplicationText.Builder(getString(if (v.fasting) R.string.fasting else R.string.eating)).build()
        return when (type) {
            ComplicationType.RANGED_VALUE -> RangedValueComplicationData.Builder(v.fraction * 100f, 0f, 100f, desc).setText(text).build()
            ComplicationType.SHORT_TEXT -> ShortTextComplicationData.Builder(text, desc).setTitle(PlainComplicationText.Builder(if (v.fasting) "F" else "E").build()).build()
            else -> null
        }
    }
}
