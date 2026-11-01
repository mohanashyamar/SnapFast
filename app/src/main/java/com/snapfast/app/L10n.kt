package com.snapfast.app

import android.app.LocaleManager
import android.content.Context
import android.content.res.Configuration
import android.os.Build
import android.os.LocaleList
import androidx.annotation.StringRes
import java.util.Locale

/**
 * Localized strings for non-Compose code (view model messages, insight tips, food names, billing errors).
 * Falls back to the English text passed in when no Context is set (plain JVM unit tests).
 */
object L10n {
    @Volatile var ctx: Context? = null

    fun f(@StringRes id: Int, en: String, vararg args: Any): String =
        ctx?.let { c -> runCatching { ArabicAddress.override(c, id)?.let { t -> if (args.isEmpty()) t else t.format(*args) } ?: c.getString(id, *args) }.getOrNull() } ?: if (args.isEmpty()) en else en.format(*args)

    /** BCP-47 tags shipped in res/xml/locales_config.xml; "" = follow the device. */
    val supported = listOf("", "en", "ar", "hi", "es", "pt-BR", "fr", "de", "in", "ja", "tr", "ru", "zh-CN", "ta")

    fun displayName(tag: String): String = Locale.forLanguageTag(if (tag == "in") "id" else tag).let { it.getDisplayName(it) }
        .replaceFirstChar { it.titlecase(Locale.forLanguageTag(tag)) }

    private fun prefs(c: Context) = c.getSharedPreferences("snapfast", Context.MODE_PRIVATE)

    fun current(c: Context): String =
        if (Build.VERSION.SDK_INT >= 33) c.getSystemService(LocaleManager::class.java).applicationLocales.toLanguageTags().let { t ->
            supported.firstOrNull { it.isNotEmpty() && t.startsWith(it) } ?: if (t.startsWith("id")) "in" else ""
        } else prefs(c).getString("lang", "") ?: ""

    /** API 33+: system per-app language. Older: stored pref applied in MainActivity.attachBaseContext. */
    fun set(c: Context, tag: String) {
        prefs(c).edit().putString("lang", tag).apply()
        if (Build.VERSION.SDK_INT >= 33)
            c.getSystemService(LocaleManager::class.java).applicationLocales =
                if (tag.isEmpty()) LocaleList.getEmptyLocaleList() else LocaleList.forLanguageTags(tag)
    }

    fun wrap(base: Context): Context {
        if (Build.VERSION.SDK_INT >= 33) return base
        val tag = prefs(base).getString("lang", "") ?: ""
        if (tag.isEmpty()) return base
        val loc = Locale.forLanguageTag(tag); Locale.setDefault(loc)
        val cfg = Configuration(base.resources.configuration).apply { setLocale(loc); setLayoutDirection(loc) }
        return base.createConfigurationContext(cfg)
    }
}
