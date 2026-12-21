package com.wugan666.komari

import android.os.Build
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

    override fun onDestroy() {
        // The engine dies with the activity, and the terminals with it.
        if (isFinishing) TerminalService.stop(this)
        super.onDestroy()
    }
}
