package com.snapfast.app.share

import android.content.Context
import android.content.Intent
import android.graphics.*
import androidx.core.content.FileProvider
import java.io.File

/** Renders a 1080×1350 share card (streak + fasts) and opens the system share sheet. No account or server. */
object ShareCard {
    data class Content(val headline: String, val sub: String, val footer: String, val progress: Float, val primary: Int, val bg: Int, val onBg: Int,
                       val persona: com.snapfast.app.domain.Persona? = null, val art: com.snapfast.app.ui.art.ArtColors? = null)

    fun render(c: Content): Bitmap {
        val w = 1080; val h = 1350
        val bmp = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888); val cv = Canvas(bmp)
        cv.drawColor(c.bg)
        val p = Paint(Paint.ANTI_ALIAS_FLAG)
        val cx = w / 2f; val cy = 520f; val r = 300f
        if (c.persona != null && c.art != null) { // v1.0 share card: art only, no body data
            cv.save(); cv.translate(cx - 360f, 80f); com.snapfast.app.ui.art.PersonaPainter.drawPublic(cv, c.persona, 720f, 720f, c.art, 1f); cv.restore()
            p.style = Paint.Style.FILL; p.color = c.onBg; p.textAlign = Paint.Align.CENTER; p.typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD); p.textSize = 80f
            cv.drawText(c.headline, cx, 900f, p); p.typeface = Typeface.DEFAULT; p.textSize = 52f; drawWrapped(cv, c.sub, cx, 1010f, w - 160f, p)
            p.textSize = 40f; p.alpha = 170; cv.drawText(c.footer, cx, h - 90f, p); return bmp
        }
        p.style = Paint.Style.STROKE; p.strokeCap = Paint.Cap.ROUND
        p.strokeWidth = 90f; p.color = c.primary; p.alpha = 40
        cv.drawCircle(cx, cy, r, p)
        p.alpha = 255; p.strokeWidth = 60f
        cv.drawArc(RectF(cx - r, cy - r, cx + r, cy + r), -90f, 360f * c.progress.coerceIn(0.02f, 1f), false, p)
        p.style = Paint.Style.FILL; p.color = c.onBg; p.textAlign = Paint.Align.CENTER
        p.typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        p.textSize = 96f; while (p.measureText(c.headline) > 520f && p.textSize > 40f) p.textSize -= 4f; cv.drawText(c.headline, cx, cy + p.textSize * 0.35f, p)
        p.typeface = Typeface.DEFAULT; p.textSize = 52f
        drawWrapped(cv, c.sub, cx, 1000f, w - 160f, p)
        p.textSize = 40f; p.alpha = 170; cv.drawText(c.footer, cx, h - 90f, p)
        return bmp
    }

    private fun drawWrapped(cv: Canvas, text: String, cx: Float, y0: Float, maxW: Float, p: Paint) {
        var y = y0; var line = ""
        for (word in text.split(' ')) {
            val t = if (line.isEmpty()) word else "$line $word"
            if (p.measureText(t) > maxW && line.isNotEmpty()) { cv.drawText(line, cx, y, p); y += p.textSize * 1.3f; line = word } else line = t
        }
        if (line.isNotEmpty()) cv.drawText(line, cx, y, p)
    }

    fun share(ctx: Context, bmp: Bitmap, text: String, chooserTitle: String) {
        val dir = File(ctx.cacheDir, "share").apply { mkdirs() }
        val f = File(dir, "snapfast_progress.png"); f.outputStream().use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }
        val uri = FileProvider.getUriForFile(ctx, ctx.packageName + ".fileprovider", f)
        val i = Intent(Intent.ACTION_SEND).setType("image/png").putExtra(Intent.EXTRA_STREAM, uri).putExtra(Intent.EXTRA_TEXT, text)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        ctx.startActivity(Intent.createChooser(i, chooserTitle).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }
}

/** Friend invites without a backend: a Play Store link carrying an install referrer with a random invite code. */
object Invite {
    fun newCode(rnd: java.util.Random = java.security.SecureRandom()): String {
        val a = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; return (1..8).map { a[rnd.nextInt(a.length)] }.joinToString("")
    }
    fun link(code: String, pkg: String = "com.snapfast.app") =
        "https://play.google.com/store/apps/details?id=$pkg&referrer=utm_source%3Dinvite%26utm_content%3D$code"
    fun share(ctx: Context, message: String, title: String) {
        val i = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, message)
        ctx.startActivity(Intent.createChooser(i, title).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    }
}
