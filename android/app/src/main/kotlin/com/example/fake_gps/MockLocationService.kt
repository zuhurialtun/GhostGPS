package com.example.fake_gps

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.Service
import android.content.Context
import android.content.Intent
import android.location.Location
import android.location.LocationManager
import android.location.provider.ProviderProperties
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
import androidx.core.app.NotificationCompat

class MockLocationService : Service() {

    private var locationManager: LocationManager? = null
    private var mockLocationHandler: Handler? = null
    private var mockLocationRunnable: Runnable? = null
    private var currentLat: Double = 0.0
    private var currentLon: Double = 0.0
    private val CHANNEL_ID = "MockLocationChannel"
    private var wakeLock: android.os.PowerManager.WakeLock? = null

    override fun onCreate() {
        super.onCreate()
        locationManager = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        createNotificationChannel()

        // Acquire WakeLock to keep CPU running
        val powerManager = getSystemService(Context.POWER_SERVICE) as android.os.PowerManager
        wakeLock = powerManager.newWakeLock(android.os.PowerManager.PARTIAL_WAKE_LOCK, "GhostGPS::MockLocationWakelock")
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent != null) {
            val action = intent.action
            
            // 1. Update data if available so notification is correct
            if (action == "START" || action == "UPDATE") {
                val lat = intent.getDoubleExtra("latitude", 0.0)
                val lon = intent.getDoubleExtra("longitude", 0.0)
                currentLat = lat
                currentLon = lon
            }

            // 2. ALWAYS start foreground immediately to satisfy Android requirement
            // This prevents ForegroundServiceDidNotStartInTimeException even on STOP action
            try {
                val notification = createNotification()
                startForeground(1, notification)
                
                // Also update the notification manager in case startForeground doesn't refresh UI immediately on some devices for updates
                val mNotificationManager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                mNotificationManager.notify(1, notification)
            } catch (e: Exception) {
                // Ignore
            }

            // 3. Handle Logic
            if (action == "START" || action == "UPDATE") {
                if (mockLocationRunnable == null) {
                   startMocking()
                }
            } else if (action == "STOP") {
                stopMocking()
                stopForeground(true)
                stopSelf()
            }
        }
        return START_NOT_STICKY
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val serviceChannel = NotificationChannel(
                CHANNEL_ID,
                "Ghost GPS Active",
                NotificationManager.IMPORTANCE_LOW
            )
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(serviceChannel)
        }
    }

    private fun createNotification(): Notification {
        val stopIntent = Intent(this, MockLocationService::class.java)
        stopIntent.action = "STOP"
        val pendingStopIntent = android.app.PendingIntent.getService(
            this, 
            0, 
            stopIntent, 
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or android.app.PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle("Ghost GPS Running")
            .setContentText("Mocking location: $currentLat, $currentLon")
            .setSmallIcon(android.R.drawable.ic_menu_mylocation) // Use a proper icon if available
            .addAction(android.R.drawable.ic_delete, "Stop", pendingStopIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true) // Prevent annoying alerts on updates
            .build()
    }

    private fun startMocking() {
        // Acquire lock
        wakeLock?.acquire(10*60*1000L /*10 minutes timeout just in case*/)

        // Ensure providers are ready
        try {
            addTestProvider(LocationManager.GPS_PROVIDER)
            addTestProvider(LocationManager.NETWORK_PROVIDER)
        } catch (e: Exception) {
            // Providers might already exist or permission issues
        }

        try {
            locationManager?.setTestProviderEnabled(LocationManager.GPS_PROVIDER, true)
            locationManager?.setTestProviderEnabled(LocationManager.NETWORK_PROVIDER, true)
        } catch (e: SecurityException) {
            // Permission lost or not granted. Stop trying to mock.
            stopMocking()
            stopSelf()
            return
        } catch (e: Exception) {
            // Other errors
        }

        mockLocationHandler = Handler(Looper.getMainLooper())
        mockLocationRunnable = object : Runnable {
            override fun run() {
                setMockLocation(LocationManager.GPS_PROVIDER, currentLat, currentLon)
                setMockLocation(LocationManager.NETWORK_PROVIDER, currentLat, currentLon)
                // Faster updates to prevent real GPS from slipping in
                mockLocationHandler?.postDelayed(this, 300) 
            }
        }
        mockLocationHandler?.post(mockLocationRunnable!!)
    }

    private fun stopMocking() {
        if (mockLocationHandler != null && mockLocationRunnable != null) {
            mockLocationHandler?.removeCallbacks(mockLocationRunnable!!)
            mockLocationHandler = null
            mockLocationRunnable = null
        }
        try {
            locationManager?.removeTestProvider(LocationManager.GPS_PROVIDER)
            locationManager?.removeTestProvider(LocationManager.NETWORK_PROVIDER)
        } catch (e: Exception) {
            // Ignore
        }
        
        if (wakeLock?.isHeld == true) {
            wakeLock?.release()
        }
        
        // Broadcast that we stopped so Flutter UI can update
        val broadcastIntent = Intent("com.example.fake_gps.STOP_MOCKING")
        sendBroadcast(broadcastIntent)
    }

    private fun addTestProvider(provider: String) {
        try {
            locationManager?.addTestProvider(
                provider,
                false,
                false,
                false,
                false,
                true,
                true,
                true,
                ProviderProperties.POWER_USAGE_LOW,
                ProviderProperties.ACCURACY_FINE
            )
        } catch (e: Exception) {
            // Ignore if exists
        }
    }

    private fun setMockLocation(provider: String, latitude: Double, longitude: Double) {
        val mockLocation = Location(provider)
        mockLocation.latitude = latitude
        mockLocation.longitude = longitude
        mockLocation.altitude = 100.0 // Non-zero altitude
        mockLocation.time = System.currentTimeMillis()
        mockLocation.speed = 0.0f
        mockLocation.bearing = 0.0f
        mockLocation.accuracy = 1.0f // High accuracy to override others
        mockLocation.elapsedRealtimeNanos = SystemClock.elapsedRealtimeNanos()

        // Add realistic extras
        val extras = android.os.Bundle()
        extras.putInt("satellites", 12)
        mockLocation.extras = extras

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            mockLocation.bearingAccuracyDegrees = 0.1f
            mockLocation.verticalAccuracyMeters = 0.1f
            mockLocation.speedAccuracyMetersPerSecond = 0.1f
        }

        try {
            locationManager?.setTestProviderLocation(provider, mockLocation)
        } catch (e: Exception) {
            // Handle error usually if provider removed
        }
    }

    override fun onBind(intent: Intent?): IBinder? {
        return null
    }

    override fun onDestroy() {
        stopMocking()
        super.onDestroy()
    }
}
