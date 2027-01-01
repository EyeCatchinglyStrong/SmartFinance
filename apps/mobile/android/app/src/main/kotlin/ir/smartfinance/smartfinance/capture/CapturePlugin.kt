package ir.smartfinance.smartfinance.capture

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.provider.Telephony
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
        if (call.method == "capturePermissions") {
            val listener = ComponentName(context, FinanceNotificationListener::class.java)
            val notificationAccess = if (android.os.Build.VERSION.SDK_INT >= 27) {
                context.getSystemService(NotificationManager::class.java)
                    .isNotificationListenerAccessGranted(listener)
            } else {
                android.provider.Settings.Secure.getString(
                    context.contentResolver, "enabled_notification_listeners"
                ).orEmpty().split(':').any { ComponentName.unflattenFromString(it) == listener }
            }
            result.success(mapOf(
                "sms" to (context.checkSelfPermission(Manifest.permission.RECEIVE_SMS) == PackageManager.PERMISSION_GRANTED),
                "notifications" to notificationAccess,
            ))
            return
        }
        if (call.method == "openNotificationAccess") {
            val activity = context as? Activity
            if (activity == null) {
                result.error("NO_ACTIVITY", "Settings require an activity", null)
                return
            }
            try {
                activity.startActivity(android.content.Intent(android.provider.Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                result.success(null)
            } catch (_: android.content.ActivityNotFoundException) {
                result.error("NO_SETTINGS", "Notification access settings unavailable", null)
            }
            return
        }
        if (call.method == "requestSmsPermission" || call.method == "requestSmsHistoryPermission") {
            val activity = context as? Activity
            if (activity == null) {
                result.success(false)
                return
            }
            val permission = if (call.method == "requestSmsHistoryPermission") {
                Manifest.permission.READ_SMS
            } else {
                Manifest.permission.RECEIVE_SMS
            }
            if (activity.checkSelfPermission(permission) == PackageManager.PERMISSION_GRANTED) {
                result.success(true)
            } else if (permissionResult == null) {
                permissionResult = result
                activity.requestPermissions(arrayOf(permission), REQUEST_SMS)
            } else {
                result.success(false)
            }
            return
        }
        if (call.method !in setOf("drainInbox", "ack", "inboxStats", "updateAllowList", "readSmsInbox")) {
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
                    "readSmsInbox" -> readSmsInbox(call)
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

    private fun readSmsInbox(call: MethodCall): Map<String, Any?> {
        check(context.checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED)
        val senders = AllowList(context).smsSenders().toList()
        val after = call.argument<Number>("afterId")?.toLong() ?: 0L
        if (senders.isEmpty()) return mapOf("items" to emptyList<Any>(), "lastId" to after)
        val earliest = System.currentTimeMillis() - 90L * 24 * 60 * 60 * 1000
        val since = (call.argument<Number>("sinceMillis")?.toLong() ?: earliest).coerceAtLeast(earliest)
        val limit = (call.argument<Int>("limit") ?: 50).coerceIn(1, 100)
        val placeholders = senders.joinToString(",") { "?" }
        val rows = mutableListOf<Map<String, Any>>()
        var lastId = after
        var scanned = 0
        context.contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            arrayOf("_id", "address", "date", "body"),
            "_id > ? AND date >= ? AND lower(address) IN ($placeholders)",
            (listOf(after.toString(), since.toString()) + senders).toTypedArray(),
            "_id ASC",
        )?.use { cursor ->
            while (scanned < limit && cursor.moveToNext()) {
                scanned++
                lastId = cursor.getLong(0)
                val body = cursor.getString(3).orEmpty()
                if (body.isNotEmpty() && body.length <= 4096) {
                    rows.add(mapOf(
                        "id" to lastId,
                        "sender" to cursor.getString(1),
                        "receivedAt" to cursor.getLong(2),
                        "body" to body,
                    ))
                }
            }
        } ?: error("SMS inbox query unavailable")
        return mapOf("items" to rows, "lastId" to lastId, "hasMore" to (scanned == limit))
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
