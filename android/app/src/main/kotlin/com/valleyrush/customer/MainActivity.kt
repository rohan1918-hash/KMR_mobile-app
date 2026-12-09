package com.valleyrush.customer

import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import android.view.Display
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        applyPeakRefreshRate()
        createNotificationChannels()
    }

    override fun onResume() {
        super.onResume()
        applyPeakRefreshRate()
    }

    /**
     * Prefers a 120 Hz display mode at the current resolution; falls back to 90 Hz
     * when 120 Hz is unavailable, or the highest supported mode up to 120 Hz.
     */
    @Suppress("DEPRECATION")
    private fun applyPeakRefreshRate() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) return
        val activeDisplay: Display? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            display ?: windowManager.defaultDisplay
        } else {
            windowManager.defaultDisplay
        }
        val d = activeDisplay ?: return
        val current = d.mode
        val sameResModes = d.supportedModes.filter {
            it.physicalWidth == current.physicalWidth && it.physicalHeight == current.physicalHeight
        }
        val chosen = sameResModes
            .filter { it.refreshRate in 118.5f..122.0f }
            .maxByOrNull { it.refreshRate }
            ?: sameResModes
                .filter { it.refreshRate in 88.5f..92.0f }
                .maxByOrNull { it.refreshRate }
            ?: sameResModes
                .filter { it.refreshRate <= 122.0f }
                .maxByOrNull { it.refreshRate }
            ?: return

        val params = window.attributes
        var changed = false
        if (params.preferredDisplayModeId != chosen.modeId) {
            params.preferredDisplayModeId = chosen.modeId
            changed = true
        }
        if (params.preferredRefreshRate != chosen.refreshRate) {
            params.preferredRefreshRate = chosen.refreshRate
            changed = true
        }
        if (changed) {
            window.attributes = params
        }
    }

    /**
     * The server sends order alerts on "orders" (pops up on screen, with sound, so
     * they are noticed with the phone locked) and everything else on "general".
     */
    private fun createNotificationChannels() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        val sound = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
        val audio = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val orders = NotificationChannel("orders", "Orders", NotificationManager.IMPORTANCE_HIGH).apply {
            description = "Order placed, packed, out for delivery and delivered"
            enableVibration(true)
            setSound(sound, audio)
        }
        val general = NotificationChannel("general", "Account and offers", NotificationManager.IMPORTANCE_DEFAULT).apply {
            description = "Account updates, offers and announcements"
        }
        manager.createNotificationChannels(listOf(orders, general))
    }
}
