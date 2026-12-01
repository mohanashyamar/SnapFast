package com.snapfast.app

import com.snapfast.app.ai.*
import com.snapfast.app.domain.AddedFat
import com.snapfast.app.domain.CuisineDb
import com.snapfast.app.domain.FatAnswer
import kotlinx.coroutines.runBlocking
import org.junit.Assert.*
import org.junit.Test
import java.io.File

/** Online meal vision: reject non-food, keep real plates, never invent Mixed meal. */
class VisionMealTest {
    private fun loadDb() {
        if (CuisineDb.dishes.isEmpty()) {
            CuisineDb.load(listOf("src/main/assets/dishes.json", "app/src/main/assets/dishes.json").map(::File).first { it.exists() }.readText())
        }
    }

    private fun fixture(name: String) = javaClass.classLoader!!.getResourceAsStream("vision/$name")!!.use { it.readBytes() }

    @Test fun blanketPhotoRejectsAndDropsInventedMacros() {
        val jpg = fixture("blanket-mixed-meal.jpg")
        assertTrue(jpg.size > 10_000)
        assertEquals(0xFF.toByte(), jpg[0])
        assertEquals(0xD8.toByte(), jpg[1])
        val json = fixture("blanket-reject.json").decodeToString()
        for (source in listOf("grok", "gemini")) {
            val e = VisionMealParser.parse(json, null, source)
            assertEquals(MealVisionStatus.REJECT, e.status)
            assertFalse(e.isFood)
            assertTrue(e.items.isEmpty())
            assertEquals(0, e.calories)
            assertEquals(0, e.grams)
            assertEquals(0f, e.proteinG, 0.01f)
            assertFalse(e.canLog)
            assertEquals("fabric, not a meal", e.rejectReason)
            assertFalse(e.items.any { it.name.equals(FoodDb.default.name, true) })
            assertNotEquals(FoodDb.default.kcal, e.calories)
            assertFalse(e.source.contains("heuristic"))
            assertFalse(e.source.contains("mlkit"))
        }
    }

    @Test fun foodJsonScalesDbAndKeepsUnmatchedItem() {
        loadDb()
        val json = """
            {"is_food":true,"needs_user_review":false,"confidence":0.86,"reject_reason":null,"cuisine_hint":"gulf",
             "items":[
               {"name":"Chicken kabsa","grams":400,"calories":999,"protein_g":1,"carbs_g":1,"fat_g":1},
               {"name":"Mystery stew xyz","grams":200,"calories":300,"protein_g":20,"carbs_g":10,"fat_g":15}
             ]}
        """.trimIndent()
        val grok = VisionMealParser.parse(json, "gulf", "grok")
        val gemini = GeminiVisionAnalyzer.parse(json, "gulf")
        val kabsa = CuisineDb.dishes.first { it.key == "kabsa" }
        for (e in listOf(grok, gemini)) {
            assertEquals(MealVisionStatus.OK, e.status)
            assertTrue(e.canLog)
            assertTrue(e.source.endsWith("+db"))
            assertEquals((kabsa.kcal * 400f / kabsa.grams).toInt().toFloat(), e.items[0].kcal.toFloat(), 1.5f)
            assertEquals(300, e.items[1].kcal)
            assertFalse(e.items.any { it.name == FoodDb.default.name && it.kcal == FoodDb.default.kcal && it.grams == FoodDb.default.grams })
        }
        assertEquals("grok+db", grok.source)
        assertEquals("gemini+db", gemini.source)
    }

    @Test fun lowConfidenceAndUnknownMacrosNeedReview() {
        val low = VisionMealParser.parse(
            """{"is_food":true,"confidence":0.3,"items":[{"name":"Soup","grams":200,"calories":80,"protein_g":4,"carbs_g":8,"fat_g":3}]}""",
            null, "grok")
        assertEquals(MealVisionStatus.REVIEW, low.status)
        assertTrue(low.canLog)
        assertEquals(80, low.calories)

        val unknown = VisionMealParser.parse(
            """{"is_food":true,"confidence":0.7,"needs_user_review":true,"items":[{"name":"Dark plate","grams":100,"calories":-1,"protein_g":-1,"carbs_g":-1,"fat_g":-1}]}""",
            null, "gemini")
        assertEquals(MealVisionStatus.REVIEW, unknown.status)
        assertFalse(unknown.items[0].macrosKnown)
        assertEquals(0, unknown.calories)
        assertFalse(unknown.canLog)
        assertNotEquals(FoodDb.default.name, unknown.items[0].name)
    }

    @Test fun emptyAndLegacyPayloadsDoNotInventMixedMeal() {
        val empty = VisionMealParser.parse("{}", null, "grok")
        assertEquals(MealVisionStatus.REJECT, empty.status)
        assertTrue(empty.items.isEmpty())
        assertEquals(0, empty.calories)

        val legacy = CloudNutritionAnalyzer.parse(
            """{"confidence":0.82,"items":[{"name":"Salmon","grams":150,"calories":300,"protein_g":34,"carbs_g":0,"fat_g":18}]}""")
        assertEquals(300, legacy.calories)
        assertEquals(MealVisionStatus.OK, legacy.status)
        assertEquals("cloud", legacy.source)
        assertEquals(Confidence.HIGH, legacy.level)
    }

    @Test fun promptIsFaithNeutralAndForbidsInventedMacros() {
        val p = VisionPrompts.prompt("vegetarian", "gulf").lowercase()
        assertTrue(p.contains("is_food=false"))
        assertTrue(p.contains("do not invent"))
        assertTrue(p.contains("vegetarian"))
        assertTrue(p.contains("gulf"))
        for (word in listOf("allah", "ramadan", "bible", "quran", "scripture")) assertFalse(p.contains(word))
        assertEquals(VisionPrompts.prompt(null, null), GeminiVisionAnalyzer.prompt(null, null))
    }

    @Test fun scaledSizeCapsTheLongEdge() {
        assertEquals(1024 to 768, MealJpeg.scaledSize(4000, 3000))
        assertEquals(1024 to 205, MealJpeg.scaledSize(4000, 800))
        assertEquals(800 to 600, MealJpeg.scaledSize(800, 600))
        assertEquals(200 to 100, MealJpeg.scaledSize(200, 100))
    }

    @Test fun uprightSizeSwapsAxesForPortraitExif() {
        assertEquals(3000 to 4000, MealJpeg.uprightSize(4000, 3000, 6))
        assertEquals(3000 to 4000, MealJpeg.uprightSize(4000, 3000, 8))
        assertEquals(4000 to 3000, MealJpeg.uprightSize(4000, 3000, 1))
        assertEquals(768 to 1024, MealJpeg.scaledSize(3000, 4000))
        assertTrue(MealJpeg.swapsAxes(5))
        assertFalse(MealJpeg.swapsAxes(3))
    }

    @Test fun looseNameKeepsModelMacros() {
        loadDb()
        val json = """
            {"is_food":true,"confidence":0.9,"items":[
              {"name":"Spiced chicken rice bowl","grams":400,"calories":610,"protein_g":28,"carbs_g":70,"fat_g":22}
            ]}
        """.trimIndent()
        val e = VisionMealParser.parse(json, "gulf", "grok")
        assertEquals(610, e.items[0].kcal)
        assertFalse(e.source.endsWith("+db"))
        assertEquals("grok", e.source)
    }

    @Test fun ninthItemIsDropped() {
        val items = (1..9).joinToString(",") { i ->
            """{"name":"Food $i","grams":50,"calories":40,"protein_g":1,"carbs_g":6,"fat_g":1}"""
        }
        val e = VisionMealParser.parse("""{"is_food":true,"confidence":0.9,"items":[$items]}""", null, "grok")
        assertEquals(MealItems.MAX, e.items.size)
        assertEquals("Food 1", e.items.first().name)
        assertEquals("Food 8", e.items.last().name)
    }

    @Test fun promptAsksForLabelsScaleAndEightItems() {
        val p = VisionPrompts.instruction.lowercase()
        assertTrue(p.contains("up to 8 items"))
        assertTrue(p.contains("nutrition facts"))
        assertTrue(p.contains("25 cm"))
        assertTrue(p.contains("do not add oil"))
        for (word in listOf("allah", "ramadan", "bible", "quran", "scripture")) assertFalse(p.contains(word))
    }

    @Test fun retryOnceOnServerErrorAndNotOnReject() = runBlocking {
        var calls = 0
        val flaky = VisionTransport { _, _, _, _, _ ->
            calls++
            if (calls == 1) VisionHttp(502, "upstream") else VisionHttp(200, """{"is_food":true,"confidence":0.9,"items":[{"name":"Rice","grams":180,"calories":230,"protein_g":4,"carbs_g":50,"fat_g":1}]}""")
        }
        val ok = client(flaky).analyzeJpeg("grok", byteArrayOf(1), null)
        assertEquals(2, calls)
        assertEquals(MealVisionStatus.OK, ok.status)
        assertEquals(230, ok.calories)

        calls = 0
        val down = VisionTransport { _, _, _, _, _ -> calls++; VisionHttp(502, "upstream") }
        val failed = client(down).analyzeJpeg("grok", byteArrayOf(1), null)
        assertEquals(VisionRetry.ATTEMPTS, calls)
        assertEquals("failed", failed.errorCode)

        calls = 0
        val reject = VisionTransport { _, _, _, _, _ -> calls++; VisionHttp(200, fixture("blanket-reject.json").decodeToString()) }
        assertEquals(MealVisionStatus.REJECT, client(reject).analyzeJpeg("grok", byteArrayOf(1), null).status)
        assertEquals(1, calls)
    }

    @Test fun quotaCountsFoodOnly() {
        val food = MealEstimate(listOf(MealItem("Rice", 180, 230, 4f, 50f, 1f)), confidence = 0.8f, labels = listOf("Rice"), source = "grok")
        val review = food.copy(needsUserReview = true, confidence = 0.4f)
        assertTrue(ScanAccounting.countsTowardQuota(food))
        assertTrue(ScanAccounting.countsTowardQuota(review))
        assertFalse(ScanAccounting.countsTowardQuota(MealEstimate.problem("timeout", "grok")))
        val reject = VisionMealParser.parse(fixture("blanket-reject.json").decodeToString(), null, "grok")
        assertFalse(ScanAccounting.countsTowardQuota(reject))
    }

    @Test fun itemsRoundTripAndOilStaysOffUntilChosen() {
        val est = MealEstimate(listOf(MealItem("Rice", 200, 260, 5f, 56f, 1f)), confidence = 0.9f, labels = listOf("Rice"), source = "grok")
        assertEquals(AddedFat.BEFORE_CHOICE, FatAnswer.NONE)
        assertEquals(0f, est.addedFatG, 0.01f)
        assertEquals(260, est.forLog().sumOf { it.kcal })
        val heavier = est.withGrams(0, 100)
        assertEquals(100, heavier.items[0].grams)
        assertEquals(130, heavier.items[0].kcal)
        val saved = MealItems.encode(heavier.forLog())
        val back = MealItems.decode(saved)
        assertEquals(heavier.items[0].name, back[0].name)
        assertEquals(100, back[0].grams)
        assertEquals(130, back[0].kcal)
        assertTrue(MealItems.decode("").isEmpty())
        assertEquals("ALTER TABLE `meals` ADD COLUMN `itemsJson` TEXT NOT NULL DEFAULT ''", com.snapfast.app.data.SnapFastDb.MIGRATION_3_4_SQL)
    }

    @Test fun grokClientPostsProviderAndHonorsErrors() = runBlocking {
        val blanket = fixture("blanket-reject.json").decodeToString()
        var body = ""
        var calls = 0
        var headers: Map<String, String> = emptyMap()
        val transport = VisionTransport { _, h, b, _, _ ->
            calls++; body = b; headers = h; VisionHttp(200, blanket)
        }
        val proxy = client(transport)
        val est = GrokVisionAnalyzer(proxy).analyzeBytes(byteArrayOf(9, 9, 9), "dinner")
        val sent = org.json.JSONObject(body)
        assertEquals("grok", sent.getString("provider"))
        assertEquals("dinner", sent.getString("hint"))
        assertEquals("gulf", sent.getString("cuisine"))
        assertTrue(sent.getString("image_base64").isNotBlank())
        assertEquals("test", headers["X-Firebase-AppCheck"])
        assertEquals(MealVisionStatus.REJECT, est.status)
        assertEquals(0, est.calories)
        assertEquals(1, calls)

        val offline = VisionProxyClient("https://vision.snapfast.test/v1", "", { emptyMap() }, transport, { false }, { _ -> byteArrayOf() }, { null })
        assertEquals(MealVisionStatus.OFFLINE, offline.analyzeJpeg("grok", byteArrayOf(1), null).status)
        assertEquals(1, calls)

        val quota = VisionProxyClient("https://vision.snapfast.test/v1", "", { emptyMap() },
            VisionTransport { _, _, _, _, _ -> VisionHttp(429, """{"error":"quota"}""") }, { true }, { _ -> byteArrayOf() }, { null })
        val q = quota.analyzeJpeg("grok", byteArrayOf(1), null)
        assertEquals(MealVisionStatus.QUOTA, q.status)
        assertFalse(q.canLog)
        assertEquals(0, q.calories)

        val down = VisionProxyClient("https://vision.snapfast.test/v1", "", { emptyMap() },
            VisionTransport { _, _, _, _, _ -> VisionHttp(502, "upstream") }, { true }, { _ -> byteArrayOf() }, { null })
        assertEquals("failed", down.analyzeJpeg("grok", byteArrayOf(1), null).errorCode)

        val rate = VisionProxyClient("https://vision.snapfast.test/v1", "", { emptyMap() },
            VisionTransport { _, _, _, _, _ -> VisionHttp(429, """{"error":"rate_limited","message":"Too many photos. Wait a moment."}""") }, { true }, { _ -> byteArrayOf() }, { null })
        val paced = rate.analyzeJpeg("grok", byteArrayOf(1), null)
        assertEquals(MealVisionStatus.RATE, paced.status)
        assertFalse(paced.canLog)
        assertEquals(0, paced.calories)

        val unready = VisionProxyClient("https://vision.snapfast.test/v1", "", { emptyMap() },
            VisionTransport { _, _, _, _, _ -> VisionHttp(503, """{"error":"unavailable"}""") }, { true }, { _ -> byteArrayOf() }, { null })
        assertEquals(MealVisionStatus.UNAVAILABLE, unready.analyzeJpeg("grok", byteArrayOf(1), null).status)

        val bare = VisionProxyClient("", "", { emptyMap() }, transport, { true }, { _ -> byteArrayOf() }, { null })
        assertEquals(MealVisionStatus.UNAVAILABLE, GrokVisionAnalyzer(bare).analyzeBytes(byteArrayOf(1), null).status)
    }

    @Test fun routeStaysOnRejectAndFailoversOnlyOnServerError() = runBlocking {
        var geminiCalls = 0
        val reject = VisionMealParser.parse(fixture("blanket-reject.json").decodeToString(), null, "grok")
        val kept = routeMeal("grok", allowOnDevice = false, geminiDirect = true,
            grok = { reject },
            gemini = { geminiCalls++; error("gemini should not run") },
            onDevice = { error("on-device should not run") })
        assertEquals(0, geminiCalls)
        assertEquals(MealVisionStatus.REJECT, kept.status)
        assertEquals(0, kept.calories)

        val food = MealEstimate(listOf(MealItem("Rice", 180, 230, 4f, 50f, 1f)), confidence = 0.8f, labels = listOf("Rice"), source = "gemini")
        val failedOver = routeMeal("grok", false, true,
            grok = { MealEstimate.problem("timeout", "grok") },
            gemini = { geminiCalls++; food },
            onDevice = { error("on-device") })
        assertEquals(1, geminiCalls)
        assertEquals(MealVisionStatus.OK, failedOver.status)
        assertTrue(failedOver.source.endsWith("+failover"))
        assertEquals(230, failedOver.calories)

        val noKey = routeMeal("grok", false, false,
            grok = { MealEstimate.problem("failed", "grok") },
            gemini = { error("no key") },
            onDevice = { error("on-device") })
        assertEquals(MealVisionStatus.FAILED, noKey.status)

        val debug = routeMeal("on_device", true, false,
            grok = { error("grok") },
            gemini = { error("gemini") },
            onDevice = { MealEstimate(emptyList(), confidence = 0.2f, labels = emptyList(), source = "on_device", isFood = false) })
        assertEquals("on_device", debug.source)
        assertFalse(debug.canLog)

        val release = routeMeal("on_device", false, false,
            grok = { food.copy(source = "grok") },
            gemini = { error("gemini") },
            onDevice = { error("on-device hidden") })
        assertEquals("grok", release.source)
    }

    @Test fun silentMixedMealIsNotLogged() {
        val raw = """{"is_food":true,"confidence":0.95,"items":[{"name":"Mixed meal","grams":350,"calories":500,"protein_g":25,"carbs_g":55,"fat_g":18}]}"""
        val est = VisionMealParser.parse(raw, null, "grok")
        assertEquals(MealVisionStatus.REJECT, est.status)
        assertEquals(0, est.calories)
        assertFalse(est.canLog)
        assertTrue(est.items.isEmpty())
    }

    @Test fun consentIsRequiredUntilTheUserAgrees() {
        assertTrue(VisionConsent.needed(AnalyzerIds.GROK, false))
        assertTrue(VisionConsent.needed(AnalyzerIds.GEMINI, false))
        assertFalse(VisionConsent.needed(AnalyzerIds.GROK, true))
        assertFalse(VisionConsent.needed(AnalyzerIds.ON_DEVICE, false))
    }

    @Test fun analyzerIdsMigrateLegacyDefaultsToGrok() {
        assertEquals("grok", AnalyzerIds.migrate(null))
        assertEquals("grok", AnalyzerIds.migrate("on_device"))
        assertEquals("grok", AnalyzerIds.migrate("cloud"))
        assertEquals("grok", AnalyzerIds.migrate("cloud_stub"))
        assertEquals("gemini", AnalyzerIds.migrate("gemini"))
        assertEquals("grok", AnalyzerIds.migrate("grok"))
    }

    private fun client(transport: VisionTransport) = VisionProxyClient(
        url = "https://vision.snapfast.test/v1",
        proxyKey = "",
        extraHeaders = { mapOf("X-Firebase-AppCheck" to "test") },
        transport = transport,
        online = { true },
        jpeg = { _ -> byteArrayOf() },
        cuisine = { "gulf" },
    )

}
