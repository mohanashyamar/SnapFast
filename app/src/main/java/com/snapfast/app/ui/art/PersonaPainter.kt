package com.snapfast.app.ui.art

import android.graphics.*
import com.snapfast.app.domain.Persona
import kotlin.math.*

/**
 * Original persona artwork, drawn in code on an android.graphics.Canvas so the same drawing
 * serves Compose (via nativeCanvas), the share card and the home-screen widget bitmap.
 * No raster assets: keeps APK growth tiny. No holy or deity imagery, no body shapes.
 *
 * @param progress 0..1 of the current fast
 * @param phase 0..1 ambient loop phase (0 = still)
 * @param burst 0..1 goal-reached flourish (0 = none)
 * @param resting cycle/sick/travel rest variant; @param paused dimmed "resting garden" variant
 */
data class ArtColors(val primary: Int, val secondary: Int, val tertiary: Int, val surface: Int, val onSurface: Int)

object PersonaPainter {
    private val p = Paint(Paint.ANTI_ALIAS_FLAG)
    private val path = Path()

    /** Widget and share cards. Faith and cultural symbols stay off these surfaces. */
    fun drawsSymbol(persona: Persona) = persona == Persona.LANTERN || persona == Persona.DIYA || persona == Persona.OLIVE || persona == Persona.LOTUS

    fun drawPublic(c: Canvas, persona: Persona, w: Float, h: Float, col: ArtColors, progress: Float,
                   phase: Float = 0f, burst: Float = 0f, resting: Boolean = false, paused: Boolean = false) {
        if (drawsSymbol(persona)) neutralNight(c, w, h, col) else draw(c, persona, w, h, col, progress, phase, burst, resting, paused)
    }

    /** Full moon and round stars. The same neutral night used for every faith mode on Today. */
    private fun neutralNight(c: Canvas, w: Float, h: Float, col: ArtColors) {
        c.save()
        val s = min(w, h); c.translate((w - s) / 2f, (h - s) / 2f); c.scale(s / 100f, s / 100f)
        fill(a(col.primary, .35f)); c.drawCircle(68f, 28f, 12f, p)
        fill(a(col.onSurface, .9f)); c.drawCircle(22f, 22f, 1.6f, p); c.drawCircle(40f, 14f, 1.2f, p); c.drawCircle(18f, 40f, 1.1f, p); c.drawCircle(78f, 48f, 1.3f, p)
        c.restore()
    }

    fun draw(c: Canvas, persona: Persona, w: Float, h: Float, col: ArtColors, progress: Float,
             phase: Float = 0f, burst: Float = 0f, resting: Boolean = false, paused: Boolean = false) {
        val pr = progress.coerceIn(0f, 1f)
        c.save()
        val s = min(w, h); c.translate((w - s) / 2f, (h - s) / 2f); c.scale(s / 100f, s / 100f) // 100×100 design space
        p.reset(); p.isAntiAlias = true
        when (persona) {
            Persona.PLANT -> plant(c, col, pr, phase, burst, flower = true)
            Persona.HERB -> herb(c, col, pr, phase, burst)
            Persona.LOTUS -> lotus(c, col, pr, phase, burst)
            Persona.PATH -> mountain(c, col, pr, phase, burst)
            Persona.LANTERN -> lantern(c, col, pr, phase, burst)
            Persona.DIYA -> diya(c, col, pr, phase, burst)
            Persona.OLIVE -> olive(c, col, pr, phase, burst)
            Persona.BUBBLES -> bubbles(c, col, pr, phase, burst)
            Persona.TIDE -> tide(c, col, pr, phase, burst)
            Persona.SUNRISE -> sunrise(c, col, pr, phase, burst)
        }
        if (resting) wateringCan(c, col)
        if (paused) { p.style = Paint.Style.FILL; p.color = col.surface; p.alpha = 90; c.drawRect(0f, 0f, 100f, 100f, p); p.alpha = 255 }
        c.restore()
    }

    private fun a(color: Int, alpha: Float) = Color.argb((alpha.coerceIn(0f, 1f) * 255).toInt(), Color.red(color), Color.green(color), Color.blue(color))
    private fun fill(color: Int) { p.style = Paint.Style.FILL; p.color = color; p.shader = null }
    private fun stroke(color: Int, wd: Float) { p.style = Paint.Style.STROKE; p.color = color; p.strokeWidth = wd; p.strokeCap = Paint.Cap.ROUND; p.shader = null }
    private fun lerp(a: Float, b: Float, t: Float) = a + (b - a) * t.coerceIn(0f, 1f)
    private fun seg(pr: Float, from: Float, to: Float) = ((pr - from) / (to - from)).coerceIn(0f, 1f)
    private val SOIL = 0xFF8D6E63.toInt(); private val GOLD = 0xFFF2B544.toInt(); private val AQUA = 0xFF4FB3D9.toInt()

    private fun ground(c: Canvas, col: ArtColors) { fill(a(col.primary, .18f)); c.drawOval(14f, 82f, 86f, 96f, p) }

    private fun leaf(c: Canvas, x: Float, y: Float, len: Float, ang: Float, color: Int) {
        if (len < 0.5f) return
        c.save(); c.translate(x, y); c.rotate(ang)
        path.reset(); path.moveTo(0f, 0f); path.quadTo(len * .5f, -len * .38f, len, 0f); path.quadTo(len * .5f, len * .38f, 0f, 0f)
        fill(color); c.drawPath(path, p); stroke(a(Color.WHITE, .35f), .7f); c.drawLine(len * .1f, 0f, len * .85f, 0f, p)
        c.restore()
    }

    private fun plant(c: Canvas, col: ArtColors, pr: Float, ph: Float, burst: Float, flower: Boolean) {
        ground(c, col)
        fill(SOIL); c.drawOval(40f, 80f, 60f, 88f, p) // seed mound
        val sway = sin(ph * 2 * PI).toFloat() * 3f
        val stem = lerp(2f, 46f, seg(pr, .1f, .8f))
        if (pr < .1f) { fill(0xFF6D4C41.toInt()); c.drawOval(46f, 77f, 54f, 83f, p); return }
        stroke(col.primary, 2.6f); path.reset(); path.moveTo(50f, 82f); path.quadTo(50f + sway, 82f - stem * .6f, 50f + sway, 82f - stem); c.drawPath(path, p)
        val top = 82f - stem
        leaf(c, 50f + sway * .4f, 82f - stem * .35f, lerp(0f, 18f, seg(pr, .2f, .5f)), -150f, col.primary)
        leaf(c, 50f + sway * .5f, 82f - stem * .5f, lerp(0f, 20f, seg(pr, .35f, .65f)), -30f, a(col.primary, .85f))
        leaf(c, 50f + sway * .8f, 82f - stem * .75f, lerp(0f, 14f, seg(pr, .55f, .85f)), -140f, a(col.primary, .75f))
        if (flower && pr >= .85f) {
            val open = seg(pr, .85f, 1f) * (1f + .25f * burst)
            for (i in 0 until 6) { c.save(); c.translate(50f + sway, top); c.rotate(i * 60f + burst * 40f)
                fill(col.tertiary); c.drawOval(-3.5f * open, -13f * open, 3.5f * open, 0f, p); c.restore() }
            fill(GOLD); c.drawCircle(50f + sway, top, 3.5f, p)
        } else if (pr > .7f) { fill(col.tertiary); c.drawOval(47f + sway, top - 7f, 53f + sway, top + 1f, p) }
        sparkle(c, col, burst, 50f, top)
    }

    private fun herb(c: Canvas, col: ArtColors, pr: Float, ph: Float, burst: Float) {
        // window box pot with sprigs of a culinary herb
        fill(0xFFB7795A.toInt()); path.reset(); path.moveTo(30f, 70f); path.lineTo(70f, 70f); path.lineTo(65f, 92f); path.lineTo(35f, 92f); path.close(); c.drawPath(path, p)
        fill(0xFFA0694D.toInt()); c.drawRect(28f, 66f, 72f, 72f, p)
        val sway = sin(ph * 2 * PI).toFloat() * 2f
        val n = 1 + (pr * 4).toInt().coerceAtMost(4)
        for (i in 0 until n) {
            val x = 38f + i * 6f; val hgt = lerp(6f, 34f, seg(pr, i * .15f, .6f + i * .1f))
            stroke(col.primary, 1.6f); c.drawLine(x, 67f, x + sway, 67f - hgt, p)
            var y = 67f - hgt * .3f
            while (y > 67f - hgt) { leaf(c, x + sway * .6f, y, 7f, -160f, col.primary); leaf(c, x + sway * .6f, y - 3f, 7f, -20f, a(col.primary, .8f)); y -= 7f }
        }
        sparkle(c, col, burst, 50f, 30f)
    }

    private fun lotus(c: Canvas, col: ArtColors, pr: Float, ph: Float, burst: Float) {
        // abstract: sun arc travelling over a calm pond line, ripples widen; ivory with a gold accent
        stroke(a(col.onSurface, .25f), 1.2f); c.drawArc(RectF(14f, 22f, 86f, 94f), 180f, 180f, false, p)
        val ang = Math.toRadians(180.0 + 180.0 * pr); val sx = 50f + 36f * cos(ang).toFloat(); val sy = 58f + 36f * sin(ang).toFloat()
        fill(a(GOLD, .25f + .1f * sin(ph * 2 * PI).toFloat())); c.drawCircle(sx, sy, 9f, p); fill(GOLD); c.drawCircle(sx, sy, 5.5f, p)
        stroke(col.secondary, 1.6f); c.drawLine(10f, 62f, 90f, 62f, p)
        val rip = pr * 3f + ph
        for (i in 0 until 3) { val r = ((rip + i) % 3f) * 9f + 4f; stroke(a(col.primary, (1f - r / 32f).coerceIn(0f, .7f)), 1.2f); c.drawOval(50f - r * 1.6f, 70f - r * .35f, 50f + r * 1.6f, 70f + r * .35f, p) }
        if (pr >= 1f) { stroke(col.primary, 2f); c.drawOval(22f, 64f, 78f, 76f, p) } // ripple circle completes
        sparkle(c, col, burst, sx, sy)
    }

    private fun mountain(c: Canvas, col: ArtColors, pr: Float, ph: Float, burst: Float) {
        fill(a(col.secondary, .55f)); path.reset(); path.moveTo(6f, 90f); path.lineTo(40f, 30f); path.lineTo(58f, 56f); path.lineTo(70f, 42f); path.lineTo(96f, 90f); path.close(); c.drawPath(path, p)
        fill(a(Color.WHITE, .7f)); path.reset(); path.moveTo(40f, 30f); path.lineTo(46f, 41f); path.lineTo(40f, 38f); path.lineTo(34f, 41f); path.close(); c.drawPath(path, p)
        // switchback path with steps
        val pts = listOf(14f to 88f, 34f to 78f, 22f to 66f, 38f to 54f, 30f to 44f, 40f to 31f)
        stroke(a(col.onSurface, .35f), 1.4f); p.pathEffect = DashPathEffect(floatArrayOf(2f, 2.5f), 0f)
        path.reset(); path.moveTo(pts[0].first, pts[0].second); pts.drop(1).forEach { path.lineTo(it.first, it.second) }; c.drawPath(path, p); p.pathEffect = null
        val t = pr * (pts.size - 1); val i = t.toInt().coerceAtMost(pts.size - 2); val f = t - i
        val x = lerp(pts[i].first, pts[i + 1].first, f); val y = lerp(pts[i].second, pts[i + 1].second, f)
        fill(col.primary); c.drawCircle(x, y - 2f + sin(ph * 2 * PI).toFloat(), 3.2f, p)
        if (pr >= 1f) { stroke(col.onSurface, 1.4f); c.drawLine(40f, 31f, 40f, 16f, p); fill(col.tertiary); path.reset(); path.moveTo(40f, 16f); path.lineTo(52f + 2f * burst, 19f); path.lineTo(40f, 22f); path.close(); c.drawPath(path, p) }
        sparkle(c, col, burst, 40f, 20f)
    }

    private fun lantern(c: Canvas, col: ArtColors, pr: Float, ph: Float, burst: Float) {
        // deep blue night, crescent fills, lantern brightens toward iftar. No buildings, script or sacred symbols.
        fill(0xFF1D2B53.toInt()); c.drawRoundRect(4f, 4f, 96f, 96f, 18f, 18f, p)
        for ((sx, sy) in listOf(18f to 18f, 80f to 26f, 70f to 12f, 26f to 40f, 88f to 50f)) { fill(a(Color.WHITE, .5f + .3f * sin((ph + sx / 100f) * 2 * PI).toFloat())); c.drawCircle(sx, sy, .9f, p) }
        // crescent: lit disk minus offset disk, offset shrinks with progress
        fill(a(GOLD, .9f)); c.drawCircle(76f, 22f, 9f, p); fill(0xFF1D2B53.toInt()); c.drawCircle(76f + lerp(4f, 9f, 1f - pr) , 20f, 8.5f, p)
        val glow = lerp(.15f, .75f, pr) + .2f * burst
        p.shader = RadialGradient(46f, 60f, 34f, intArrayOf(a(GOLD, glow), a(GOLD, 0f)), null, Shader.TileMode.CLAMP); p.style = Paint.Style.FILL; c.drawCircle(46f, 60f, 34f, p); p.shader = null
        stroke(0xFFC9A55B.toInt(), 1.4f); c.drawLine(46f, 26f, 46f, 36f, p); c.drawArc(RectF(42f, 22f, 50f, 30f), 180f, 180f, false, p)
        fill(0xFFC9A55B.toInt()); path.reset(); path.moveTo(38f, 40f); path.lineTo(54f, 40f); path.lineTo(48f, 35f); path.lineTo(44f, 35f); path.close(); c.drawPath(path, p)
        fill(a(GOLD, lerp(.35f, 1f, pr))); c.drawRoundRect(36f, 40f, 56f, 76f, 6f, 6f, p)
        stroke(0xFFC9A55B.toInt(), 1.6f); c.drawRoundRect(36f, 40f, 56f, 76f, 6f, 6f, p); c.drawLine(46f, 40f, 46f, 76f, p)
        for (yy in listOf(49f, 58f, 67f)) { c.drawLine(36f, yy, 56f, yy, p) }
        fill(0xFFC9A55B.toInt()); c.drawRect(38f, 76f, 54f, 80f, p)
        fill(a(Color.WHITE, lerp(.2f, .95f, pr))); c.drawOval(43f, 52f + sin(ph * 2 * PI).toFloat(), 49f, 62f, p)
    }

    private fun diya(c: Canvas, col: ArtColors, pr: Float, ph: Float, burst: Float) {
        // abstract geometric pattern fills as segments around a small clay lamp; flame grows. No deity, Om or temple.
        val segs = 12; val filled = (pr * segs).toInt()
        for (i in 0 until segs) { c.save(); c.translate(50f, 58f); c.rotate(i * 30f)
            fill(if (i < filled) a(if (i % 2 == 0) 0xFFE8752A.toInt() else 0xFFC6283B.toInt(), .85f) else a(col.onSurface, .08f))
            path.reset(); path.moveTo(0f, -18f); path.lineTo(6f, -30f); path.lineTo(0f, -42f); path.lineTo(-6f, -30f); path.close(); c.drawPath(path, p)
            c.restore() }
        stroke(a(0xFFE8752A.toInt(), .5f), 1f); c.drawCircle(50f, 58f, 16f, p)
        fill(0xFFB5602C.toInt()); path.reset(); path.moveTo(36f, 62f); path.quadTo(50f, 78f, 64f, 62f); path.lineTo(58f, 62f); path.lineTo(50f, 58f); path.lineTo(42f, 62f); path.close(); c.drawPath(path, p)
        if (pr <= .02f) return // unlit at start
        val fh = lerp(5f, 16f, pr) * (1f + .08f * sin(ph * 2 * PI).toFloat()) * (1f + .2f * burst)
        p.shader = RadialGradient(50f, 56f - fh / 2, fh, intArrayOf(a(GOLD, .6f), a(GOLD, 0f)), null, Shader.TileMode.CLAMP); p.style = Paint.Style.FILL; c.drawCircle(50f, 56f - fh / 2, fh, p); p.shader = null
        fill(0xFFFFB300.toInt()); path.reset(); path.moveTo(50f, 58f - fh); path.quadTo(55f, 54f, 50f, 58f); path.quadTo(45f, 54f, 50f, 58f - fh); c.drawPath(path, p)
        fill(0xFFFFF3C4.toInt()); c.drawOval(48.6f, 54f - fh * .3f, 51.4f, 58f, p)
    }

    private fun olive(c: Canvas, col: ArtColors, pr: Float, ph: Float, burst: Float) {
        // arched window; light widens; an olive branch gains leaves. No crosses, saints or icons.
        val purple = 0xFF6B5B95.toInt()
        fill(a(purple, .18f)); c.drawRoundRect(20f, 10f, 80f, 92f, 30f, 30f, p)
        val wd = lerp(4f, 54f, pr)
        p.shader = LinearGradient(50f, 10f, 50f, 92f, intArrayOf(a(GOLD, .55f + .1f * sin(ph * 2 * PI).toFloat()), a(GOLD, .05f)), null, Shader.TileMode.CLAMP); p.style = Paint.Style.FILL
        c.save(); c.clipRect(50f - wd / 2, 0f, 50f + wd / 2, 100f); c.drawRoundRect(22f, 12f, 78f, 90f, 28f, 28f, p); c.restore(); p.shader = null
        stroke(purple, 1.6f); c.drawRoundRect(20f, 10f, 80f, 92f, 30f, 30f, p)
        stroke(0xFF6D7F3A.toInt(), 1.6f); path.reset(); path.moveTo(26f, 84f); path.quadTo(50f, 70f, 74f, 60f); c.drawPath(path, p)
        val leaves = (pr * 7).toInt() + if (pr >= 1f) 1 else 0
        for (i in 0 until leaves) { val t = (i + 1) / 9f; val x = lerp(26f, 74f, t); val y = lerp(84f, 60f, t) + 3f
            leaf(c, x, y, 8f, if (i % 2 == 0) -60f else 40f, 0xFF7E8F45.toInt()) }
        if (pr >= 1f) { fill(0xFF55603A.toInt()); c.drawOval(70f, 56f, 76f, 62f, p) }
        sparkle(c, col, burst, 50f, 30f)
    }

    private fun bubbles(c: Canvas, col: ArtColors, pr: Float, ph: Float, burst: Float) {
        fill(a(AQUA, .12f)); c.drawRoundRect(14f, 8f, 86f, 94f, 24f, 24f, p)
        val n = 3 + (pr * 9).toInt()
        for (i in 0 until n) {
            val seed = (i * 37 % 23) / 23f
            val y = 90f - (((seed + ph * .5f + i * .07f) % 1f) * 78f) * (.4f + .6f * pr)
            val x = 22f + seed * 56f + sin((ph + seed) * 2 * PI).toFloat() * 3f
            val r = 2.5f + (i % 4) * 1.6f + if (burst > 0f) burst * 3f else 0f
            stroke(a(col.primary, .8f - burst * .6f), 1.3f); c.drawCircle(x, y, r, p); fill(a(Color.WHITE, .6f)); c.drawCircle(x - r * .35f, y - r * .35f, r * .25f, p)
        }
        stroke(a(col.primary, .35f), 1.2f); c.drawRoundRect(14f, 8f, 86f, 94f, 24f, 24f, p)
    }

    private fun tide(c: Canvas, col: ArtColors, pr: Float, ph: Float, burst: Float) {
        val rose = 0xFFB97A95.toInt(); val lav = 0xFF9C8AC4.toInt()
        stroke(a(lav, .6f), 1.4f); c.drawArc(RectF(60f, 10f, 82f, 32f), -90f, 360f * pr, false, p) // moon-phase-like arc, not religious
        fill(0xFFEBD9C3.toInt()); c.drawRect(8f, 78f, 92f, 94f, p) // shore
        val level = lerp(80f, 48f, pr)
        path.reset(); path.moveTo(8f, 94f); path.lineTo(8f, level)
        var x = 8f; while (x <= 92f) { path.lineTo(x, level + sin(((x / 20f) + ph) * 2 * PI).toFloat() * 2.2f); x += 2f }
        path.lineTo(92f, 94f); path.close()
        p.shader = LinearGradient(0f, level, 0f, 94f, intArrayOf(a(lav, .7f), a(rose, .4f)), null, Shader.TileMode.CLAMP); p.style = Paint.Style.FILL; c.drawPath(path, p); p.shader = null
        if (pr >= 1f) { // shell on shore
            c.save(); c.translate(74f, 88f); c.scale(1f + .2f * burst, 1f + .2f * burst)
            fill(0xFFF3C6B5.toInt()); path.reset(); path.moveTo(-6f, 2f); path.quadTo(0f, -10f, 6f, 2f); path.close(); c.drawPath(path, p)
            stroke(rose, .7f); for (k in -2..2) c.drawLine(0f, 2f, k * 2.2f, -5f, p); c.restore()
        }
    }

    private fun sunrise(c: Canvas, col: ArtColors, pr: Float, ph: Float, burst: Float) {
        val sy = lerp(82f, 36f, pr)
        p.shader = RadialGradient(50f, sy, 40f, intArrayOf(a(GOLD, .35f + .1f * sin(ph * 2 * PI).toFloat()), a(GOLD, 0f)), null, Shader.TileMode.CLAMP); p.style = Paint.Style.FILL; c.drawCircle(50f, sy, 40f, p); p.shader = null
        fill(0xFFF6A343.toInt()); c.drawCircle(50f, sy, lerp(9f, 13f, pr), p)
        if (pr >= 1f) for (i in 0 until 8) { c.save(); c.translate(50f, sy); c.rotate(i * 45f + burst * 20f); stroke(0xFFF6A343.toInt(), 1.6f); c.drawLine(0f, -17f, 0f, -22f - 3f * burst, p); c.restore() }
        fill(a(col.primary, .55f)); path.reset(); path.moveTo(0f, 100f); path.lineTo(0f, 74f); path.quadTo(28f, 58f, 56f, 76f); path.quadTo(80f, 64f, 100f, 72f); path.lineTo(100f, 100f); path.close(); c.drawPath(path, p)
        fill(col.primary); path.reset(); path.moveTo(0f, 100f); path.lineTo(0f, 84f); path.quadTo(40f, 72f, 100f, 86f); path.lineTo(100f, 100f); path.close(); c.drawPath(path, p)
    }

    private fun wateringCan(c: Canvas, col: ArtColors) {
        fill(a(col.secondary, .95f)); c.drawRoundRect(68f, 70f, 86f, 86f, 3f, 3f, p)
        stroke(col.secondary, 2f); c.drawLine(68f, 74f, 60f, 66f, p); c.drawArc(RectF(72f, 62f, 84f, 74f), 180f, 180f, false, p)
        fill(a(AQUA, .8f)); c.drawCircle(58f, 70f, 1f, p); c.drawCircle(56f, 74f, 1f, p)
    }

    private fun sparkle(c: Canvas, col: ArtColors, burst: Float, x: Float, y: Float) {
        if (burst <= 0f) return
        for (i in 0 until 8) { val ang = i * PI / 4; val r = 8f + burst * 14f
            fill(a(GOLD, 1f - burst)); c.drawCircle(x + (cos(ang) * r).toFloat(), y + (sin(ang) * r).toFloat(), 1.4f, p) }
    }

    /** Water glass with a wave; level jumps when still. */
    fun glass(c: Canvas, w: Float, h: Float, col: ArtColors, level: Float, phase: Float, sparkle: Float = 0f) {
        c.save(); val s = min(w, h); c.translate((w - s) / 2f, (h - s) / 2f); c.scale(s / 100f, s / 100f)
        path.reset(); path.moveTo(28f, 10f); path.lineTo(72f, 10f); path.lineTo(66f, 92f); path.lineTo(34f, 92f); path.close()
        c.save(); c.clipPath(path)
        val top = lerp(92f, 14f, level.coerceIn(0f, 1f))
        val wave = Path(); wave.moveTo(20f, 100f); wave.lineTo(20f, top); var x = 20f
        while (x <= 80f) { wave.lineTo(x, top + sin(((x / 18f) + phase) * 2 * PI).toFloat() * (if (level in .01f..0.99f) 2f else 0f)); x += 2f }
        wave.lineTo(80f, 100f); wave.close(); fill(a(AQUA, .75f)); c.drawPath(wave, p)
        c.restore()
        stroke(a(col.onSurface, .55f), 2f); c.drawPath(path, p)
        if (sparkle > 0f) sparkle(c, col, sparkle, 50f, 18f)
        c.restore()
    }
}
