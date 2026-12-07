package com.offlinesos.mesh

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.offlinesos.mesh/platform"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isIgnoringBatteryOptimizations" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                            result.success(pm.isIgnoringBatteryOptimizations(packageName))
                        } else {
                            result.success(true)
                        }
                    }

                    "openBatteryOptimizationSettings" -> {
                        try {
                            val batteryListIntent = Intent(
                                Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS
                            )
                            batteryListIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(batteryListIntent)
                            result.success(true)
                        } catch (_: Exception) {
                            try {
                                val appSettingsIntent = Intent(
                                    Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                    Uri.parse("package:$packageName")
                                )
                                appSettingsIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                startActivity(appSettingsIntent)
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("BATTERY_SETTINGS_ERR", e.message, null)
                            }
                        }
                    }

                    "openBluetoothSettings" -> {
                        openSystemSettings(Settings.ACTION_BLUETOOTH_SETTINGS, result)
                    }

                    "openLocationSettings" -> {
                        openSystemSettings(
                            Settings.ACTION_LOCATION_SOURCE_SETTINGS,
                            result
                        )
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun openSystemSettings(action: String, result: MethodChannel.Result) {
        try {
            val intent = Intent(action)
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            result.success(true)
        } catch (e: Exception) {
            result.error("SYSTEM_SETTINGS_ERR", e.message, null)
        }
    }
}