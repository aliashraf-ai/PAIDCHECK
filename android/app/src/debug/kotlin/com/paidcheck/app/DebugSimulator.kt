package com.paidcheck.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import androidx.core.app.NotificationCompat

/**
 * Debug-only notification poster for the in-app simulator (§16 M2.6a).
 * Posts system notifications from the app itself to exercise the listener.
 */
object DebugSimulator {
    private const val CHANNEL_ID = "paidcheck_simulator_channel"
    private var notificationId = 1000

    fun postNotification(context: Context, title: String, text: String): Boolean {
        return try {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channel = NotificationChannel(
                CHANNEL_ID,
                "PaidCheck Simulator",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Simulated bank payment notifications for testing"
            }
            manager.createNotificationChannel(channel)

            val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.ic_dialog_info)
                .setContentTitle(title)
                .setContentText(text)
                .setStyle(NotificationCompat.BigTextStyle().bigText(text))
                .setPriority(NotificationCompat.PRIORITY_HIGH)
                .setAutoCancel(true)
                .build()

            manager.notify(notificationId++, notification)
            true
        } catch (_: Exception) {
            false
        }
    }
}
