package ir.smartfinance.smartfinance.capture

import android.content.Context
import ir.smartfinance.smartfinance.BuildConfig
import java.util.Locale

internal class AllowList(context: Context) {
    private val preferences = context.getSharedPreferences("capture_allow_list", Context.MODE_PRIVATE)

    fun allowsSms(sender: String): Boolean =
        normalize(sender) in smsSenders()

    fun smsSenders(): Set<String> =
        preferences.getStringSet("senders", emptySet()).orEmpty().toSet()

    fun allowsNotification(packageName: String): Boolean {
        // A saved debug allow-list can outlive an opt-in build.
        if (
            packageName == "ir.smartfinance.notifyhelper" &&
            (BuildConfig.BUILD_TYPE != "debug" || !BuildConfig.SYNTHETIC_NOTIFICATION_CAPTURE)
        ) {
            return false
        }
        return packageName in preferences.getStringSet("packages", emptySet()).orEmpty()
    }

    fun update(senders: List<String>, packages: List<String>) {
        preferences.edit()
            .putStringSet("senders", senders.map(::normalize).filter(String::isNotEmpty).toSet())
            .putStringSet("packages", packages.map(String::trim).filter(String::isNotEmpty).toSet())
            .apply()
    }

    private fun normalize(sender: String) = sender.trim().lowercase(Locale.ROOT)
}
