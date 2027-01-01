package ir.smartfinance.smartfinance.capture

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import java.util.concurrent.atomic.AtomicBoolean

class InboxWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        // WorkManager starts at zero. Allow the initial run plus five retries.
        if (runAttemptCount > 5) return Result.failure()
        val completed = CountDownLatch(1)
        val succeeded = AtomicBoolean(false)
        var engine: FlutterEngine? = null
        var capture: CapturePlugin? = null
        var completion: MethodChannel? = null
        main.post {
            try {
                val loader = FlutterInjector.instance().flutterLoader()
                loader.startInitialization(applicationContext)
                loader.ensureInitializationComplete(applicationContext, null)
                val workerEngine = FlutterEngine(applicationContext)
                engine = workerEngine
                val messenger = workerEngine.dartExecutor.binaryMessenger
                capture = CapturePlugin(applicationContext, messenger)
                completion = MethodChannel(messenger, "ir.smartfinance/capture/worker").apply {
                    setMethodCallHandler { call, result ->
                        if (call.method != "complete") {
                            result.notImplemented()
                        } else {
                            succeeded.set(call.arguments == true)
                            result.success(null)
                            completed.countDown()
                        }
                    }
                }
                workerEngine.dartExecutor.executeDartEntrypoint(DartExecutor.DartEntrypoint(
                    loader.findAppBundlePath(),
                    "package:smartfinance/ingestion/ingest_main.dart",
                    "ingestMain",
                ))
            } catch (_: Exception) {
                completed.countDown()
            }
        }
        return try {
            if (completed.await(45, TimeUnit.SECONDS) && succeeded.get()) {
                CapturePlugin.notifyCaptured()
                Result.success()
            } else {
                Result.retry()
            }
        } catch (_: InterruptedException) {
            Thread.currentThread().interrupt()
            Result.retry()
        } finally {
            main.post {
                completion?.setMethodCallHandler(null)
                capture?.dispose()
                engine?.destroy()
            }
        }
    }

    companion object {
        private val main = Handler(Looper.getMainLooper())

        fun enqueue(context: Context) {
            WorkManager.getInstance(context).enqueueUniqueWork(
                "process-inbox",
                ExistingWorkPolicy.APPEND_OR_REPLACE,
                OneTimeWorkRequestBuilder<InboxWorker>().build(),
            )
        }
    }
}
