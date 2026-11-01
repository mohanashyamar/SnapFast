package com.snapfast.app

import com.snapfast.app.domain.CuisineDb
import org.junit.Assert.*
import org.junit.BeforeClass
import org.junit.Test
import java.io.File
import java.util.Locale

class CuisineTest {
    companion object {
        @BeforeClass @JvmStatic fun load() {
            val f = listOf("src/main/assets/dishes.json", "app/src/main/assets/dishes.json").map(::File).first { it.exists() }
            CuisineDb.load(f.readText())
        }
    }
    @Test fun everyCuisineHasAtLeast30Dishes() {
        val by = CuisineDb.dishes.groupBy { it.cuisine }
        CuisineDb.CUISINES.forEach { assertTrue("$it: ${by[it]?.size}", (by[it]?.size ?: 0) >= 30) }
    }
    @Test fun everyDishHasSourceAndSaneValues() = CuisineDb.dishes.forEach { d ->
        assertTrue(d.key, d.source.matches(Regex("^(FNDDS|SR|CoFID) .*")))
        assertTrue(d.key, d.grams in 1..1200 && d.kcal in 0..2000 && d.p >= 0 && d.c >= 0 && d.f >= 0)
        assertNotNull(d.names["en"])
    }
    @Test fun ramadanFoodsPresent() = listOf("dates", "harees", "thareed", "luqaimat").forEach { k ->
        assertTrue(k, CuisineDb.dishes.any { it.cuisine == "gulf" && it.key == k })
    }
    @Test fun localeDefaults() {
        assertEquals("gulf", CuisineDb.defaultFor(Locale("ar", "AE")))
        assertEquals("gulf", CuisineDb.defaultFor(Locale("en", "SA")))
        assertEquals("in_s", CuisineDb.defaultFor(Locale("ta", "IN")))
        assertEquals("in_n", CuisineDb.defaultFor(Locale("en", "IN")))
        assertEquals("br", CuisineDb.defaultFor(Locale("pt", "BR")))
        assertEquals("jp", CuisineDb.defaultFor(Locale("ja")))
        assertNull(CuisineDb.defaultFor(Locale("ru", "RU")))
    }
    @Test fun searchNativeAndFilter() {
        assertTrue(CuisineDb.search("هريس", null).any { it.key == "harees" })
        assertTrue(CuisineDb.search("", "jp").all { it.cuisine == "jp" })
        assertEquals("Harees", CuisineDb.dishes.first { it.key == "harees" }.name("en").substringBefore(" "))
        assertTrue(CuisineDb.matchLabels(listOf("Food", "Pizza"), "us").isNotEmpty() || CuisineDb.matchLabels(listOf("Bread"), "us").isNotEmpty())
    }
}
