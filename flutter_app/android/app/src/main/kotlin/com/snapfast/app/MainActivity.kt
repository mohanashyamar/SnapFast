package com.snapfast.app

import android.content.Intent
import android.os.Build
import android.os.Bundle
import com.google.android.gms.wearable.MessageClient
import com.google.android.gms.wearable.MessageEvent
import com.google.android.gms.wearable.PutDataMapRequest
import com.google.android.gms.wearable.Wearable
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var wearChannel: MethodChannel? = null
    private var shortcutChannel: MethodChannel? = null
    private var pendingShortcut: String? = null
    private var speech: SpeechBridge? = null
    private val messageListener = MessageClient.OnMessageReceivedListener { event: MessageEvent ->
        if (event.path == "/snapfast/action") {
            wearChannel?.invokeMethod("onAction", event.data.toString(Charsets.UTF_8))
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pendingShortcut = shortcutOf(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val action = shortcutOf(intent) ?: return
        pendingShortcut = action
        shortcutChannel?.invokeMethod("onShortcut", action)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val platform = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.snapfast.app/platform")
        shortcutChannel = platform
        platform.setMethodCallHandler { call, result ->
            when (call.method) {
                "sdkInt" -> result.success(Build.VERSION.SDK_INT)
                "elapsedRealtime" -> result.success(android.os.SystemClock.elapsedRealtime())
                "packageName" -> result.success(packageName)
                "webClientId" -> {
                    val id = resources.getIdentifier("default_web_client_id", "string", packageName)
                    result.success(if (id == 0) "" else getString(id))
                }
                "shortcut" -> {
                    result.success(pendingShortcut ?: "")
                    pendingShortcut = null
                }
                else -> result.notImplemented()
            }
        }
        val wear = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.snapfast.app/wear")
        wearChannel = wear
        wear.setMethodCallHandler { call, result ->
            when (call.method) {
                "status" -> status(result)
                "sync" -> sync(call.arguments, result)
                else -> result.notImplemented()
            }
        }
        Wearable.getMessageClient(this).addListener(messageListener)
        speech = SpeechBridge(this).also { it.register(flutterEngine) }
    }

    override fun onDestroy() {
        speech?.stop()
        runCatching { Wearable.getMessageClient(this).removeListener(messageListener) }
        super.onDestroy()
    }

    private fun status(result: MethodChannel.Result) {
        Wearable.getNodeClient(this).connectedNodes
            .addOnSuccessListener { nodes ->
                result.success(mapOf("paired" to nodes.isNotEmpty(), "nodes" to nodes.size))
            }
            .addOnFailureListener {
                result.success(mapOf("paired" to false, "nodes" to 0))
            }
    }

    private fun sync(arguments: Any?, result: MethodChannel.Result) {
        val data = arguments as? Map<*, *> ?: emptyMap<String, Any?>()
        runCatching {
            val request = PutDataMapRequest.create("/snapfast/fast").apply {
                dataMap.putLong("activeStart", data.long("activeStart"))
                dataMap.putInt("targetH", data.int("targetH"))
                dataMap.putInt("fastH", data.int("fastH"))
                dataMap.putInt("eatStartMin", data.int("eatStartMin"))
                dataMap.putString("protocol", data["protocol"]?.toString() ?: "")
                dataMap.putBoolean("inWindow", data["inWindow"] == true)
                dataMap.putLong("at", data.long("at"))
                dataMap.putInt("streak", data.int("streak"))
                dataMap.putInt("kcal", data.int("kcal"))
                dataMap.putInt("kcalTarget", data.int("kcalTarget"))
                dataMap.putInt("waterMl", data.int("waterMl"))
                dataMap.putInt("waterTarget", data.int("waterTarget"))
                dataMap.putBoolean("active", data["active"] == true)
                dataMap.putBoolean("calm", data["calm"] == true)
                dataMap.putString("line", data["line"]?.toString() ?: "")
            }.asPutDataRequest().setUrgent()
            Wearable.getDataClient(this).putDataItem(request)
                .addOnSuccessListener { result.success(true) }
                .addOnFailureListener { result.success(false) }
        }.onFailure { result.success(false) }
    }
}

private fun shortcutOf(intent: Intent?): String? {
    val data = intent?.data
    if (data != null && data.scheme == "snapfast") {
        when (data.host) {
            "confirm" -> return if (data.getQueryParameter("action") == "end") "confirm-end" else "confirm-start"
            "home" -> return "open-home"
        }
    }
    return when (intent?.action) {
        "com.snapfast.app.SHORTCUT_START" -> "start"
        "com.snapfast.app.SHORTCUT_END" -> "end"
        "com.snapfast.app.SHORTCUT_SNAP" -> "snap"
        "com.snapfast.app.SHORTCUT_WATER" -> "water"
        else -> null
    }
}

private fun Map<*, *>.long(key: String): Long = when (val value = this[key]) {
    is Long -> value
    is Int -> value.toLong()
    is Number -> value.toLong()
    else -> 0L
}

private fun Map<*, *>.int(key: String): Int = when (val value = this[key]) {
    is Int -> value
    is Long -> value.toInt()
    is Number -> value.toInt()
    else -> 0
}
