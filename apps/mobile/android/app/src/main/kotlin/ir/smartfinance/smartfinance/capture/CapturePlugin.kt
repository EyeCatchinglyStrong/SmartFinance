package ir.smartfinance.smartfinance.capture

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

internal class CapturePlugin(private val context: Context, messenger: BinaryMessenger) {
    private val methods = MethodChannel(messenger, "ir.smartfinance/capture")
    private val events = EventChannel(messenger, "ir.smartfinance/capture/events")
    private var permissionResult: MethodChannel.Result? = null
    private val stream = object : EventChannel.StreamHandler {
        override fun onListen(arguments: Any?, eventSink: EventChannel.EventSink?) {
            activeSink = eventSink
        }
        override fun onCancel(arguments: Any?) { activeSink = null }
    }

    init {
        methods.setMethodCallHandler(::handle)
        if (context is Activity) events.setStreamHandler(stream)
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "requestSmsPermission") {
            val activity = context as? Activity
            if (activity == null) {
                result.success(false)
                return
            }
            if (activity.checkSelfPermission(Manifest.permission.RECEIVE_SMS) == PackageManager.PERMISSION_GRANTED) {
                result.success(true)
            } else if (permissionResult == null) {
                permissionResult = result
                activity.requestPermissions(arrayOf(Manifest.permission.RECEIVE_SMS), REQUEST_SMS)
            } else {
                result.success(false)
            }
            return
        }
        if (call.method !in setOf("drainInbox", "ack", "inboxStats", "updateAllowList")) {
            result.notImplemented()
            return
        }
        CaptureExecutor.io.execute {
            try {
                val response: Any? = when (call.method) {
                    "drainInbox" -> NativeInbox(context).use { it.drain(call.argument<Int>("limit") ?: 50) }
                    "ack" -> NativeInbox(context).use {
                        it.ack(call.argument<List<String>>("contentHashes").orEmpty().take(100))
                        null
                    }
                    "inboxStats" -> NativeInbox(context).use { it.stats() }
                    else -> {
                        AllowList(context).update(
                            call.argument<List<String>>("senders").orEmpty(),
                            call.argument<List<String>>("packages").orEmpty(),
                        )
                        null
                    }
                }
                main.post { result.success(response) }
            } catch (_: Exception) {
                main.post { result.error("capture_failed", "Capture operation failed.", null) }
            }
        }
    }

    fun onPermissionsResult(requestCode: Int, grantResults: IntArray) {
        if (requestCode != REQUEST_SMS) return
        permissionResult?.success(grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED)
        permissionResult = null
    }

    fun dispose() {
        permissionResult?.success(false)
        permissionResult = null
        methods.setMethodCallHandler(null)
        if (context is Activity) {
            events.setStreamHandler(null)
            activeSink = null
        }
    }

    companion object {
        private const val REQUEST_SMS = 4901
        private val main = Handler(Looper.getMainLooper())
        private var activeSink: EventChannel.EventSink? = null

        fun notifyCaptured() {
            main.post { activeSink?.success(mapOf("type" to "captured")) }
        }
    }
}
