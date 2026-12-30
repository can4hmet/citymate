package com.citymate.citymate

import android.Manifest
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private val accountExport = AccountExportPicker(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        accountExport.register(flutterEngine.dartExecutor.binaryMessenger)
        TestNotification(this).register(flutterEngine.dartExecutor.binaryMessenger)
        PurchaseRestore(this).register(flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "citymate/location")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Android 12+ may grant only approximate location. This is
                    // sufficient for the map and never requires a GPS sample.
                    "hasForegroundPermission" -> result.success(
                        checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) ==
                            PackageManager.PERMISSION_GRANTED ||
                            checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) ==
                            PackageManager.PERMISSION_GRANTED
                    )
                    else -> result.notImplemented()
                }
            }
    }
}
