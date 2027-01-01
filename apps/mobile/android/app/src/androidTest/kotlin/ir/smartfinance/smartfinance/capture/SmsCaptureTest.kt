package ir.smartfinance.smartfinance.capture

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import androidx.test.platform.app.InstrumentationRegistry
import androidx.work.WorkInfo
import androidx.work.WorkManager
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Assume.assumeTrue
import org.junit.Before
import org.junit.Test
import java.io.File
import java.util.concurrent.TimeUnit

/** Run each phase separately via integration_test/sms_capture.py so the OS can cold-start the receiver. */
class SmsCaptureTest {
    private val context get() = InstrumentationRegistry.getInstrumentation().targetContext

    @Before
    fun requireSyntheticRun() {
        assumeTrue(
            InstrumentationRegistry.getArguments().getString("syntheticInbox") == "true",
        )
        assertTrue("Use a disposable emulator", Build.HARDWARE.startsWith("ranchu"))
        assertEquals(
            PackageManager.PERMISSION_GRANTED,
            context.checkSelfPermission(Manifest.permission.RECEIVE_SMS),
        )
    }

    private fun work() = WorkManager.getInstance(context)
        .getWorkInfosForUniqueWork("process-inbox").get(5, TimeUnit.SECONDS)

    private fun assertEmptyInbox() {
        NativeInbox(context).use { assertEquals(0L, it.stats()["pending"]) }
    }

    @Test
    fun prepare() {
        assertFalse(File(context.filesDir, "smartfinance.sqlite").exists())
        assertEmptyInbox()
        assertTrue(work().isEmpty())
        assertTrue(AllowList(context).smsSenders().isEmpty())
        // The host kills this process as soon as preparation returns.
        val preferences = context.getSharedPreferences("capture_allow_list", Context.MODE_PRIVATE)
        assertTrue(preferences.edit().putStringSet("senders", setOf("+98200033")).commit())
        assertTrue(AllowList(context).allowsSms("+98200033"))
    }

    @Test
    fun rejectedSenderLeftNoTrace() {
        assertTrue(AllowList(context).allowsSms("+98200033"))
        assertEmptyInbox()
        // A fast worker could have already acknowledged a wrongly queued message.
        assertTrue(work().isEmpty())
        assertFalse(File(context.filesDir, "smartfinance.sqlite").exists())
    }

    @Test
    fun acceptedSenderWasProcessed() {
        assertEquals(WorkInfo.State.SUCCEEDED, work().single().state)
        assertEmptyInbox()
        assertTrue(File(context.filesDir, "smartfinance.sqlite").exists())
    }
}
