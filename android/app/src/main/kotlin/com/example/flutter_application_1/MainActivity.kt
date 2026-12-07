package com.example.flutter_application_1

import android.os.Build
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "uts.mobile/device_info")
            .setMethodCallHandler { call, result ->
                if (call.method != "read") { result.notImplemented(); return@setMethodCallHandler }
                val packageInfo = packageManager.getPackageInfo(packageName, 0)
                @Suppress("DEPRECATION")
                val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                    packageInfo.longVersionCode
                } else {
                    packageInfo.versionCode.toLong()
                }
                result.success(mapOf(
                    "clientType" to "Android",
                    "deviceModel" to "${Build.MANUFACTURER} ${Build.MODEL}".trim(),
                    "osVersion" to "Android ${Build.VERSION.RELEASE} (SDK ${Build.VERSION.SDK_INT})",
                    "appVersion" to "${packageInfo.versionName}+$versionCode"
                ))
            }
    }
}
