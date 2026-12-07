package ir.smartfinance.smartfinance.capture

import android.app.Notification
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

class FinanceNotificationListener : NotificationListenerService() {
    override fun onNotificationPosted(event: StatusBarNotification) {
        val sender = event.packageName
        if (!AllowList(this).allowsNotification(sender)) return
        val notification = event.notification
        if (event.isOngoing || notification.flags and Notification.FLAG_GROUP_SUMMARY != 0) return
        val extras = notification.extras
        val text = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)
            ?: extras.getCharSequence(Notification.EXTRA_TEXT) ?: return
        val body = listOfNotNull(extras.getCharSequence(Notification.EXTRA_TITLE), text)
            .joinToString(" ").trim()
        if (body.isEmpty() || body.length > 4096) return
        val context = applicationContext
        CaptureExecutor.io.execute {
            try {
                NativeInbox(context).use { inbox ->
                    if (inbox.append("notification", sender, body, event.postTime, event.key)) {
                        CapturePlugin.notifyCaptured()
                        InboxWorker.enqueue(context)
                    }
                }
            } catch (_: Exception) {
                // Capture data must never be logged.
            }
        }
    }
}
