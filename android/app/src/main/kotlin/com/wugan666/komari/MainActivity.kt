package com.wugan666.komari

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// FlutterFragmentActivity: local_auth (app lock) shows its prompt as a fragment.
class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // komari/terminal: keep the process alive while terminals are open
        MethodChannel(messenger, "komari/terminal").setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    if (call.argument<Boolean>("active") == true) {
                        TerminalService.start(
                            this,
                            call.argument<String>("channel").orEmpty(),
                            call.argument<String>("title").orEmpty(),
                            call.argument<String>("text").orEmpty(),
                        )
                    } else {
                        TerminalService.stop(this)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        // komari/background: battery optimization and vendor auto-start, for the alert polling
        MethodChannel(messenger, "komari/background").setMethodCallHandler { call, result ->
            when (call.method) {
                "isIgnoringBatteryOptimizations" -> {
                    val power = getSystemService(Context.POWER_SERVICE) as PowerManager
                    result.success(power.isIgnoringBatteryOptimizations(packageName))
                }
                "requestIgnoreBatteryOptimizations" -> result.success(
                    tryStart(Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName"))) ||
                        tryStart(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)),
                )
                "openAutostartSettings" -> result.success(autostartIntents().any { tryStart(it) } || tryStart(appDetails()))
                "openNotificationSettings" -> result.success(
                    tryStart(Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName)) ||
                        tryStart(appDetails()),
                )
                else -> result.notImplemented()
            }
        }

        // komari/security: with the app lock on, recents show no snapshot
        MethodChannel(messenger, "komari/security").setMethodCallHandler { call, result ->
            when (call.method) {
                "setPrivate" -> {
                    if (Build.VERSION.SDK_INT >= 33) {
                        setRecentsScreenshotEnabled(call.argument<Boolean>("private") != true)
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun tryStart(intent: Intent): Boolean =
        try {
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }

    private fun appDetails() = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))

    // Vendor pages for auto-start / background management. They move between
    // system versions; whichever opens first wins, else the app's own settings.
    private fun autostartIntents(): List<Intent> {
        val maker = Build.MANUFACTURER.lowercase()
        val components = when {
            listOf("xiaomi", "redmi", "poco").any { maker.contains(it) } -> listOf(
                "com.miui.securitycenter" to "com.miui.permcenter.autostart.AutoStartManagementActivity",
            )
            listOf("huawei", "honor").any { maker.contains(it) } -> listOf(
                "com.huawei.systemmanager" to "com.huawei.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
                "com.hihonor.systemmanager" to "com.hihonor.systemmanager.startupmgr.ui.StartupNormalAppListActivity",
                "com.huawei.systemmanager" to "com.huawei.systemmanager.optimize.process.ProtectActivity",
            )
            listOf("oppo", "realme", "oneplus").any { maker.contains(it) } -> listOf(
                "com.coloros.safecenter" to "com.coloros.safecenter.permission.startup.StartupAppListActivity",
                "com.oplus.safecenter" to "com.oplus.safecenter.permission.startup.StartupAppListActivity",
                "com.coloros.safecenter" to "com.coloros.safecenter.startupapp.StartupAppListActivity",
            )
            listOf("vivo", "iqoo").any { maker.contains(it) } -> listOf(
                "com.vivo.permissionmanager" to "com.vivo.permissionmanager.activity.BgStartUpManagerActivity",
                "com.iqoo.secure" to "com.iqoo.secure.ui.phoneoptimize.BgStartUpManager",
            )
            else -> emptyList()
        }
        return components.map { (pkg, cls) -> Intent().setComponent(ComponentName(pkg, cls)) }
    }

    override fun onDestroy() {
        // The engine dies with the activity, and the terminals with it.
        if (isFinishing) TerminalService.stop(this)
        super.onDestroy()
    }
}
