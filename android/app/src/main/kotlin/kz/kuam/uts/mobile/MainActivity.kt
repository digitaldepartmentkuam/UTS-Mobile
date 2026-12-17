package kz.kuam.uts.mobile

import android.app.ActivityManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.graphics.Color
import android.os.Build
import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity (not FlutterActivity): local_auth's biometric prompt requires a FragmentActivity.
class MainActivity : FlutterFragmentActivity() {
    private var profilePrivacy = false
    private var resumed = false
    private var addedSecureFlag = false
    private var previewCover: View? = null
    private var normalTaskDescription: ActivityManager.TaskDescription? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
    }

    override fun onPause() {
        resumed = false
        if (profilePrivacy) coverProfile()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        resumed = true
        if (!profilePrivacy) uncoverProfile()
    }

    private fun coverProfile() {
        if (previewCover != null) return
        val decor = window.decorView as ViewGroup
        val cover = View(this).apply {
            setBackgroundColor(Color.BLACK)
            importantForAccessibility = View.IMPORTANT_FOR_ACCESSIBILITY_NO
        }
        decor.addView(cover, ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT)
        previewCover = cover
    }

    private fun uncoverProfile() {
        val cover = previewCover ?: return
        (cover.parent as? ViewGroup)?.removeView(cover)
        previewCover = null
    }

    override fun setTaskDescription(taskDescription: ActivityManager.TaskDescription) {
        normalTaskDescription = taskDescription
        if (profilePrivacy && Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            setBlackTaskDescription()
        } else {
            super.setTaskDescription(taskDescription)
        }
    }

    @android.annotation.TargetApi(Build.VERSION_CODES.TIRAMISU)
    private fun setBlackTaskDescription() {
        super.setTaskDescription(
            ActivityManager.TaskDescription.Builder()
                .setLabel(normalTaskDescription?.label ?: applicationInfo.loadLabel(packageManager).toString())
                .setPrimaryColor(Color.BLACK)
                .setBackgroundColor(Color.BLACK)
                .setStatusBarColor(Color.BLACK)
                .setNavigationBarColor(Color.BLACK)
                .build()
        )
    }

    private fun setProfilePrivacy(enabled: Boolean) {
        if (profilePrivacy == enabled) return
        profilePrivacy = enabled

        val secure = WindowManager.LayoutParams.FLAG_SECURE

        if (enabled && window.attributes.flags and secure == 0) {
            window.addFlags(secure)
            addedSecureFlag = true
        } else if (!enabled && addedSecureFlag) {
            window.clearFlags(secure)
            addedSecureFlag = false
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (enabled) {
                setBlackTaskDescription()
                setRecentsScreenshotEnabled(false)
            } else {
                setRecentsScreenshotEnabled(true)
                super.setTaskDescription(
                    normalTaskDescription
                        ?: ActivityManager.TaskDescription.Builder().build()
                )
            }
        }

        if (enabled && !resumed) coverProfile()
        if (!enabled && resumed) uncoverProfile()
    }

    // Channels the server's pushes address by id: normal ones, and urgent ones (heads-up). Created on
    // every start (idempotent), always before a push can arrive because the token exists only after launch.
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        manager.createNotificationChannel(
            NotificationChannel("uts_default", getString(R.string.channel_default), NotificationManager.IMPORTANCE_DEFAULT)
        )
        manager.createNotificationChannel(
            NotificationChannel("uts_urgent", getString(R.string.channel_urgent), NotificationManager.IMPORTANCE_HIGH)
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "uts.mobile/device_info")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "read" -> {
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
                    "finishAndRemoveTask" -> {
                        finishAndRemoveTask()
                        result.success(null)
                    }
                    "setProfilePrivacy" -> {
                        val enabled = call.arguments as? Boolean
                        if (enabled == null) {
                            result.error("invalid_argument", "Expected a boolean", null)
                        } else {
                            setProfilePrivacy(enabled)
                            result.success(null)
                        }
                    }
                    "profilePrivacyFrameReady" -> {
                        if (resumed) uncoverProfile()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
