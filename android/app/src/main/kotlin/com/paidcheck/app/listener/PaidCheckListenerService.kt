package com.paidcheck.app.listener

import android.content.ComponentName
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import com.paidcheck.app.bridge.PaidCheckChannel
import com.paidcheck.app.inbox.InboxStore

/**
 * Android NotificationListenerService for PaidCheck (§7.1).
 *
 * Privacy (§12):
 * - Raw notification text is NEVER stored, logged, or relayed.
 * - Extracts ONLY amount, transaction_id, sender_name, sender_digits, received_at (§12.1).
 * - SMS and messaging packages are hard-denied (§12.4).
 * - No Log.* calls containing notification content (§7.1).
 */
class PaidCheckListenerService : NotificationListenerService() {

    private var inboxStore: InboxStore? = null
    private var parser: NotificationParser? = null

    override fun onCreate() {
        super.onCreate()
        inboxStore = InboxStore(applicationContext)
        try {
            parser = NotificationParser(applicationContext)
        } catch (_: Exception) {
            // Rules will be reloaded on parse attempt if null
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return

        val packageName = sbn.packageName ?: return

        // 1. Check enabled allowlist (§7.1.1)
        if (!isPackageAllowed(packageName)) {
            return
        }

        // 2. Deny SMS and messaging apps (§7.1.2, §12.4)
        if (ParserRules.isDenied(applicationContext, packageName)) {
            return
        }

        // 3. Read extras into local variables only (§7.1.3)
        val extras = sbn.notification?.extras ?: return
        val title = extras.getCharSequence("android.title")?.toString()
        val text = extras.getCharSequence("android.text")?.toString()
        val bigText = extras.getCharSequence("android.bigText")?.toString()
        val effectiveText = if (!bigText.isNullOrBlank()) bigText else text

        // 4. Run NotificationParser (§7.1.4)
        val activeParser = parser ?: try {
            NotificationParser(applicationContext).also { parser = it }
        } catch (_: Exception) {
            null
        } ?: return

        val parsed = activeParser.parse(
            packageName = packageName,
            title = title,
            text = effectiveText,
            postTime = sbn.postTime
        ) ?: return

        // 5. Insert parsed fields into pc_inbox.db (§7.1.5)
        inboxStore?.insert(
            sourcePackage = parsed.sourcePackage,
            network = parsed.network,
            amountRaw = parsed.amountRaw,
            transactionId = parsed.transactionId,
            senderName = parsed.senderName,
            senderDigits = parsed.senderDigits,
            receivedAt = parsed.receivedAt,
            ruleId = parsed.ruleId
        )

        // Record last_payment_seen_at for health indicator (§7.1)
        val now = System.currentTimeMillis()
        getSharedPreferences("paidcheck_listener", Context.MODE_PRIVATE)
            .edit()
            .putLong("last_payment_seen_at", now)
            .apply()

        // Emit inboxUpdated event to Flutter engine (§5, §7.1.5)
        PaidCheckChannel.notifyInboxUpdated()

        // 6. Local variables (title, text, bigText) go out of scope here.
        // Raw text is never stored, logged, or printed anywhere (§7.1.6, §12.1).
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        val now = System.currentTimeMillis()
        getSharedPreferences("paidcheck_listener", Context.MODE_PRIVATE)
            .edit()
            .putLong("last_connected_at", now)
            .apply()
    }

    override fun onListenerDisconnected() {
        super.onListenerDisconnected()
        val now = System.currentTimeMillis()
        getSharedPreferences("paidcheck_listener", Context.MODE_PRIVATE)
            .edit()
            .putLong("last_disconnected_at", now)
            .apply()

        // Request rebind per §7.1
        requestRebind(ComponentName(this, PaidCheckListenerService::class.java))
    }

    private fun isPackageAllowed(packageName: String): Boolean {
        // Debug packages (com.android.shell, com.paidcheck.app) are always allowed in debug builds (§16 M2.6)
        if (com.paidcheck.app.DebugConfig.DEBUG_ALLOWLIST.containsKey(packageName)) {
            return true
        }

        val prefs = getSharedPreferences("paidcheck_packages", Context.MODE_PRIVATE)
        val enabledSet = prefs.getStringSet("enabled_packages", null)

        return if (enabledSet != null && enabledSet.isNotEmpty()) {
            enabledSet.contains(packageName)
        } else {
            // Default to allowlist packages if no custom selection saved yet (§7.2, §10.1)
            ParserRules.ALLOWLIST_PACKAGES.containsKey(packageName)
        }
    }
}
