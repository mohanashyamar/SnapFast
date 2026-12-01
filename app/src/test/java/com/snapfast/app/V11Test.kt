package com.snapfast.app

import com.snapfast.app.domain.*
import org.junit.Assert.*
import org.junit.Test

class V11Test {
    private val w = 20; private val h = 20
    @Test fun darkPhotoFlagged() = assertTrue(PhotoIssue.DARK in PhotoQuality.assess(IntArray(w * h) { 20 }, w, h))
    @Test fun flatPhotoIsBlurry() = assertEquals(setOf(PhotoIssue.BLUR), PhotoQuality.assess(IntArray(w * h) { 128 }, w, h))
    @Test fun sharpPhotoOk() = assertTrue(PhotoQuality.assess(IntArray(w * h) { i -> if ((i % w + i / w) % 2 == 0) 60 else 200 }, w, h).isEmpty())
    @Test fun glareFlagged() = assertTrue(PhotoIssue.GLARE in PhotoQuality.assess(IntArray(w * h) { i -> if (i % 5 == 0) 255 else if (i % 2 == 0) 60 else 180 }, w, h))
    @Test fun fatPriors() {
        assertTrue(FatPriors.PENDING_REVIEW)
        assertEquals(FatPriors.Level.HIGH, FatPriors.prior("Chicken Biryani"))
        assertEquals(FatPriors.Level.LOW, FatPriors.prior("Idli with sambar"))
        assertEquals(FatPriors.Level.TYPICAL, FatPriors.prior("Rice and beans"))
        assertTrue(FatPriors.asksCream("Butter chicken")); assertFalse(FatPriors.asksCream("Idli"))
    }
    @Test fun addedFat() {
        assertEquals(0f, AddedFat.grams(FatPriors.Level.HIGH, FatAnswer.NONE, false, 1f), 0.01f)
        assertEquals(22f, AddedFat.grams(FatPriors.Level.HIGH, FatAnswer.USUAL, true, 1f), 0.01f)
        assertEquals(28f, AddedFat.grams(FatPriors.Level.HIGH, FatAnswer.USUAL, false, PortionChip.DOUBLE.factor), 0.01f)
    }
    @Test fun ranges() {
        val r = CalorieRanges.of(500, 1f, true)
        assertEquals(440, r.low); assertEquals(560, r.high); assertEquals(500, r.mid)
        val wide = CalorieRanges.of(500, 0.3f, false)
        assertTrue(wide.high - wide.low > r.high - r.low); assertEquals(0, wide.low % 10)
    }
    @Test fun portions() = assertEquals(listOf(0.7f, 1f, 1.4f, 2f), PortionChip.entries.map { it.factor })
    @Test fun qualityIssuesHoldTheUpload() {
        assertTrue(PhotoQuality.holdUpload(setOf(PhotoIssue.BLUR)))
        assertFalse(PhotoQuality.holdUpload(emptySet()))
        assertEquals(FatAnswer.NONE, AddedFat.BEFORE_CHOICE)
        assertEquals(0f, AddedFat.grams(FatPriors.Level.HIGH, AddedFat.BEFORE_CHOICE, false, 1f), 0.01f)
    }
}
