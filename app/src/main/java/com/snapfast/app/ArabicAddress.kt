package com.snapfast.app

import android.content.Context
import android.content.res.Resources

/**
 * Arabic "how should we address you": Android's grammatical-gender resources need API 34+,
 * so for minSdk 26 we overlay feminine variants (assets/ar_feminine.json, keyed by string
 * resource name) on top of values-ar when the user picks the feminine form.
 */
object ArabicAddress {
    @Volatile private var cache: Map<Int, String>? = null

    fun feminine(c: Context): Boolean =
        c.getSharedPreferences("snapfast", Context.MODE_PRIVATE).getString("arAddress", "m") == "f" &&
            c.resources.configuration.locales[0].language == "ar"

    private fun map(c: Context): Map<Int, String> = cache ?: run {
        val o = org.json.JSONObject(c.assets.open("ar_feminine.json").bufferedReader().use { it.readText() })
        o.keys().asSequence().mapNotNull { k ->
            val id = c.resources.getIdentifier(k, "string", c.packageName)
            if (id != 0) id to o.getString(k) else null
        }.toMap().also { cache = it }
    }

    fun override(c: Context, id: Int): String? = if (feminine(c)) map(c)[id] else null

    /** Resources that serve the feminine Arabic text where we have it. */
    @Suppress("DEPRECATION")
    class Gendered(private val ctx: Context, base: Resources) : Resources(base.assets, base.displayMetrics, base.configuration) {
        override fun getText(id: Int): CharSequence = map(ctx)[id] ?: super.getText(id)
        override fun getText(id: Int, def: CharSequence?): CharSequence? = map(ctx)[id] ?: super.getText(id, def)
        override fun getString(id: Int): String = map(ctx)[id] ?: super.getString(id)
        override fun getString(id: Int, vararg formatArgs: Any?): String =
            map(ctx)[id]?.let { String.format(configuration.locales[0], it, *formatArgs) } ?: super.getString(id, *formatArgs)
    }
}
