package com.paidcheck.app.listener

import android.content.ComponentName
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification

/**
 * Android adapter for the listener (PRD 7.1). It only translates
 * `StatusBarNotification` into a [PostedNotification]; every decision is made
 * by [NotificationPipeline], which is tested without Android.
 *
 * Privacy (PRD 12): raw notification text is read into a local, handed to the
 * pipeline, and dropped. Nothing is logged, stored or relayed from here.
 */
class PaidCheckListenerService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn != null) handle(sbn)
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        stamp("last_connected_at")
        // Payments posted while the app was killed (PRD 7.1). Ingestion
        // de-duplicates, so replaying what is still in the shade is safe.
        try {
            activeNotifications?.forEach { handle(it) }
        } catch (_: SecurityException) {
            // Access was revoked between connect and now; nothing to catch up.
        }
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        stamp("last_disconnected_at")
        requestRebind(ComponentName(this, PaidCheckListenerService::class.java))
    }

    private fun handle(sbn: StatusBarNotification) {
        try {
            val pkg = sbn.packageName ?: return
            ListenerComponents.pipeline(applicationContext).process(
                PostedNotification(pkg, sbn.postTime) {
                    // Runs only after consent and the package policy pass.
                    val extras = sbn.notification?.extras
                    NotificationText(
                        title = extras?.getCharSequence("android.title")?.toString(),
                        text = extras?.getCharSequence("android.text")?.toString(),
                        bigText = extras?.getCharSequence("android.bigText")?.toString(),
                        textLines = extras?.getCharSequenceArray("android.textLines")
                            ?.map { it.toString() },
                    )
                },
            )
        } catch (_: Exception) {
            // A listener must never crash the process. Nothing is logged:
            // the exception message could carry notification text.
        }
    }

    private fun stamp(key: String) {
        getSharedPreferences("paidcheck_listener", Context.MODE_PRIVATE)
            .edit().putLong(key, System.currentTimeMillis()).apply()
    }
}
