package com.snapfast.app

import android.app.Activity
import android.os.Bundle
import android.util.TypedValue
import android.view.ViewGroup
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * Shown from Health Connect's privacy-policy link and the permission-usage screen.
 * The words match the in-app consent screen: write meals, water, and weight; read weight only.
 */
class HealthConnectRationaleActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val pad = dp(24)
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(pad, pad, pad, pad)
        }
        column.addView(heading("What SnapFast shares"))
        column.addView(body("Sharing is optional. SnapFast keeps your log on this phone either way."))
        column.addView(body("SnapFast writes meals, water, and weight when you leave those on."))
        column.addView(body("SnapFast reads weight only. Steps and burned energy stay out."))
        column.addView(body("Fasting sessions stay on this phone. Health Connect has no fasting record, so a fast is not filed as a workout or a meditation."))
        column.addView(body("A calorie target is not written. This is a log, not medical advice."))
        val scroll = ScrollView(this).apply {
            addView(column, ViewGroup.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT))
        }
        setContentView(scroll)
    }

    private fun heading(text: String) = TextView(this).apply {
        this.text = text
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 22f)
        setPadding(0, 0, 0, dp(12))
    }

    private fun body(text: String) = TextView(this).apply {
        this.text = text
        setTextSize(TypedValue.COMPLEX_UNIT_SP, 16f)
        setLineSpacing(0f, 1.3f)
        setPadding(0, 0, 0, dp(16))
    }

    private fun dp(value: Int): Int = (value * resources.displayMetrics.density).toInt()
}
