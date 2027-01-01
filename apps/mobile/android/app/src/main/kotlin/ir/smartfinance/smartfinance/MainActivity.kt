package ir.smartfinance.smartfinance

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import ir.smartfinance.smartfinance.capture.CapturePlugin

class MainActivity : FlutterActivity() {
    private var capture: CapturePlugin? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        capture = CapturePlugin(this, flutterEngine.dartExecutor.binaryMessenger)
        // FLAG_SECURE blocks screenshots, screen recording and the recents
        // thumbnail while a screen showing financial data is open.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ir.smartfinance/window")
            .setMethodCallHandler { call, result ->
                val secure = call.arguments as? Boolean
                if (call.method != "setSecure" || secure == null) {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (secure) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                }
                result.success(null)
            }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        capture?.onPermissionsResult(requestCode, grantResults)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        capture?.dispose()
        capture = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
