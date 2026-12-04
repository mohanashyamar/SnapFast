package com.snapfast.app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Bundle
import android.speech.RecognitionListener
import android.speech.RecognizerIntent
import android.speech.SpeechRecognizer
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/// On-device speech. Nothing is uploaded from this class.
class SpeechBridge(private val activity: MainActivity) {
    private var recognizer: SpeechRecognizer? = null

    fun register(engine: FlutterEngine) {
        val channel = MethodChannel(engine.dartExecutor.binaryMessenger, "com.snapfast.app/speech")
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "listen" -> result.success(listen(channel))
                "stop" -> {
                    stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun listen(channel: MethodChannel): Boolean {
        if (!SpeechRecognizer.isRecognitionAvailable(activity)) return false
        if (ContextCompat.checkSelfPermission(activity, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(activity, arrayOf(Manifest.permission.RECORD_AUDIO), 41)
            return false
        }
        stop()
        val next = SpeechRecognizer.createSpeechRecognizer(activity)
        recognizer = next
        next.setRecognitionListener(object : RecognitionListener {
            override fun onResults(results: Bundle?) = emit(channel, results)
            override fun onPartialResults(partialResults: Bundle?) = emit(channel, partialResults)
            override fun onError(error: Int) {}
            override fun onReadyForSpeech(params: Bundle?) {}
            override fun onBeginningOfSpeech() {}
            override fun onRmsChanged(rmsdB: Float) {}
            override fun onBufferReceived(buffer: ByteArray?) {}
            override fun onEndOfSpeech() {}
            override fun onEvent(eventType: Int, params: Bundle?) {}
        })
        val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
            putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_FREE_FORM)
            putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
        }
        next.startListening(intent)
        return true
    }

    private fun emit(channel: MethodChannel, bundle: Bundle?) {
        val words = bundle?.getStringArrayList(SpeechRecognizer.RESULTS_RECOGNITION)?.firstOrNull() ?: return
        if (words.isBlank()) return
        channel.invokeMethod("onWords", words)
    }

    fun stop() {
        recognizer?.stopListening()
        recognizer?.destroy()
        recognizer = null
    }
}
