package ir.smartfinance.smartfinance.capture

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import java.util.concurrent.Executors

internal object CaptureExecutor {
    val io = Executors.newSingleThreadExecutor()
}

class SmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Telephony.Sms.Intents.SMS_RECEIVED_ACTION) return
        val parts = Telephony.Sms.Intents.getMessagesFromIntent(intent)
        val sender = parts.firstOrNull()?.originatingAddress ?: return
        if (!AllowList(context).allowsSms(sender)) return
        if (parts.any { it.originatingAddress != sender }) return
        val receivedAt = parts.first().timestampMillis
        val pending = goAsync()
        CaptureExecutor.io.execute {
            try {
                val body = parts.joinToString("") { it.messageBody.orEmpty() }
                if (body.isNotEmpty() && body.length <= 4096) {
                    NativeInbox(context).use { inbox ->
                        if (inbox.append("sms", sender, body, receivedAt)) {
                            CapturePlugin.notifyCaptured()
                            InboxWorker.enqueue(context.applicationContext)
                        }
                    }
                }
            } catch (_: Exception) {
                // Never put captured content or associated metadata in logs.
            } finally {
                pending.finish()
            }
        }
    }
}
