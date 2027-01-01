package ir.smartfinance.smartfinance.capture

import android.content.ContextWrapper
import android.content.SharedPreferences
import androidx.test.platform.app.InstrumentationRegistry
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class NotificationAllowListTest {
    @Test
    fun helperRequiresBuildOptInAndAnAllowListEntry() {
        val instrumentation = InstrumentationRegistry.getInstrumentation()
        val context = object : ContextWrapper(instrumentation.targetContext) {
            // Keep this test's list separate from the one used by the listener.
            override fun getSharedPreferences(name: String, mode: Int): SharedPreferences =
                super.getSharedPreferences("notification-allow-list-test", mode)
        }
        val helper = "ir.smartfinance.notifyhelper"
        val bank = "com.pmb.mobile"
        val optedIn = InstrumentationRegistry.getArguments()
            .getString("syntheticNotifications") == "true"
        val allowList = AllowList(context)

        allowList.update(emptyList(), listOf(bank))
        assertTrue(allowList.allowsNotification(bank))
        assertFalse(allowList.allowsNotification(helper))

        allowList.update(emptyList(), listOf(bank, helper))
        assertEquals(optedIn, allowList.allowsNotification(helper))
        assertTrue(allowList.allowsNotification(bank))
        assertFalse(allowList.allowsNotification("$helper.other"))
        assertFalse(allowList.allowsSms(helper))
    }
}
