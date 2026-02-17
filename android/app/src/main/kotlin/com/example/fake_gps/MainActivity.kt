package com.example.fake_gps

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.location.LocationManager
import android.location.provider.ProviderProperties
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.ghostgps.fake_gps/mock"
    private var locationManager: LocationManager? = null

    private val stopReceiver = object : android.content.BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: android.content.Intent?) {
            if (intent?.action == "com.example.fake_gps.STOP_MOCKING") {
                // Determine engine safely - this is a simple approach assuming single engine
                flutterEngine?.dartExecutor?.binaryMessenger?.let {
                    MethodChannel(it, CHANNEL).invokeMethod("mockStopped", null)
                }
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        locationManager = getSystemService(Context.LOCATION_SERVICE) as LocationManager

        val filter = android.content.IntentFilter("com.example.fake_gps.STOP_MOCKING")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            registerReceiver(stopReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            registerReceiver(stopReceiver, filter)
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            if (call.method == "startMockLocation") {
                val latitude = call.argument<Double>("latitude")
                val longitude = call.argument<Double>("longitude")
                if (latitude != null && longitude != null) {
                    try {
                        startMockLocation(latitude, longitude)
                        result.success(null)
                    } catch (e: SecurityException) {
                        result.error("PERMISSION_DENIED", "Mock location permission denied", e.message)
                    } catch (e: Exception) {
                        result.error("ERROR", "Failed to set mock location", e.message)
                    }
                } else {
                    result.error("INVALID_ARGUMENT", "Latitude or longitude missing", null)
                }
            } else if (call.method == "stopMockLocation") {
                try {
                    stopMockLocation()
                    result.success(null)
                } catch (e: Exception) {
                    result.error("ERROR", "Failed to stop mock location", e.message)
                }
            } else if (call.method == "checkMockPermissions") {
                try {
                    // Try to add a test provider to see if we have permissions
                    locationManager?.addTestProvider(
                        LocationManager.GPS_PROVIDER,
                        false, false, false, false, true, true, true,
                        ProviderProperties.POWER_USAGE_LOW,
                        ProviderProperties.ACCURACY_FINE
                    )
                    // If successful, remove it immediately (cleanup) and return true
                    locationManager?.removeTestProvider(LocationManager.GPS_PROVIDER)
                    result.success(true)
                } catch (e: SecurityException) {
                    // This means we are NOT the selected mock location app
                    result.success(false)
                } catch (e: IllegalArgumentException) {
                     // Provider might already exist (e.g. if we didn't clean up properly), which means we DO have access
                     result.success(true)
                } catch (e: Exception) {
                    result.error("ERROR", "Failed to check mock permissions", e.message)
                }
            } else if (call.method == "openDeveloperSettings") {
                try {
                    val intent = android.content.Intent(android.provider.Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS)
                    intent.flags = android.content.Intent.FLAG_ACTIVITY_NEW_TASK
                    startActivity(intent)
                    result.success(null)
                } catch (e: Exception) {
                    // Fallback to general settings or show error if developer options are not enabled/accessible
                    try {
                        val intent = android.content.Intent(android.provider.Settings.ACTION_SETTINGS)
                        intent.flags = android.content.Intent.FLAG_ACTIVITY_NEW_TASK
                        startActivity(intent)
                        result.success(null)
                    } catch (e2: Exception) {
                         result.error("ERROR", "Failed to open settings", e2.message)
                    }
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private fun startMockLocation(latitude: Double, longitude: Double) {
        val intent = android.content.Intent(this, MockLocationService::class.java)
        intent.action = "START"
        intent.putExtra("latitude", latitude)
        intent.putExtra("longitude", longitude)
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun stopMockLocation() {
        val intent = android.content.Intent(this, MockLocationService::class.java)
        intent.action = "STOP"
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            startForegroundService(intent) // Services should be stopped via stopSelf or stopService, but sending STOP action is our pattern
        } else {
            startService(intent)
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        try {
            unregisterReceiver(stopReceiver)
        } catch (e: Exception) {
            // Ignore if not registered
        }
    }
}
