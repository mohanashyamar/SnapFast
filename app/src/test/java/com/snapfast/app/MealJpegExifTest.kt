package com.snapfast.app

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import androidx.exifinterface.media.ExifInterface
import com.snapfast.app.ai.MealJpeg
import com.snapfast.app.audit.AuditApp
import org.junit.Assert.assertTrue
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import org.robolectric.annotation.GraphicsMode
import java.io.ByteArrayOutputStream
import java.io.File

/** Portrait EXIF is applied before the long-edge cap, so the uploaded JPEG is upright. */
@RunWith(RobolectricTestRunner::class)
@GraphicsMode(GraphicsMode.Mode.NATIVE)
@Config(sdk = [34], application = AuditApp::class)
class MealJpegExifTest {
    @Test fun rotate90MakesALandscapeJpegPortrait() {
        val wide = Bitmap.createBitmap(80, 40, Bitmap.Config.ARGB_8888)
        val raw = ByteArrayOutputStream().also { wide.compress(Bitmap.CompressFormat.JPEG, 90, it) }.toByteArray()
        val file = File.createTempFile("meal", ".jpg")
        file.writeBytes(raw)
        ExifInterface(file.absolutePath).apply {
            setAttribute(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_ROTATE_90.toString())
            saveAttributes()
        }
        val oriented = MealJpeg.encodeBytes(file.readBytes(), ExifInterface.ORIENTATION_ROTATE_90, maxEdge = 1024, quality = 90)
        val out = BitmapFactory.decodeByteArray(oriented, 0, oriented.size)
        assertTrue(out.width < out.height)
        assertTrue(oriented.size < MealJpeg.MAX_JPEG_BYTES)
        val preview = MealJpeg.decodePreview(file.absolutePath, 1024)
        assertTrue(preview != null && preview.width < preview.height)
    }
}
