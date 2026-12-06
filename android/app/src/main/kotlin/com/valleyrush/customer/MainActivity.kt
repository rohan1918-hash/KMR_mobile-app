package com.valleyrush.customer

import android.app.NotificationChannel
import android.app.NotificationManager
import android.media.AudioAttributes
import android.media.RingtoneManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        createNotificationChannels()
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
