package com.snapfast.app.ai

import android.content.Context
import android.net.Uri
import com.google.mlkit.vision.barcode.BarcodeScannerOptions
import com.google.mlkit.vision.barcode.BarcodeScanning
import com.google.mlkit.vision.barcode.common.Barcode
import com.google.mlkit.vision.common.InputImage
import kotlinx.coroutines.tasks.await

/** On-device barcode decoding (ML Kit, bundled model) for retail product codes. */
object BarcodeReader {
    suspend fun read(ctx: Context, photo: Uri): String? {
        val opts = BarcodeScannerOptions.Builder().setBarcodeFormats(
            Barcode.FORMAT_EAN_13, Barcode.FORMAT_EAN_8, Barcode.FORMAT_UPC_A, Barcode.FORMAT_UPC_E).build()
        val scanner = BarcodeScanning.getClient(opts)
        return try {
            scanner.process(InputImage.fromFilePath(ctx, photo)).await().firstNotNullOfOrNull { it.rawValue }
        } finally { scanner.close() }
    }
}
