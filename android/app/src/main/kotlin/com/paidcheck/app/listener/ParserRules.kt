package com.paidcheck.app.listener

import android.content.Context
import android.provider.Telephony

/**
 * Rules and allowlists for the Notification Listener (§7.1, §7.2, §12.4).
 *
 * Privacy (§12.4): SMS and messaging apps are hard-denied and cannot be overridden.
 */
object ParserRules {

    /**
     * Initial allowlist candidates (§7.2). Package IDs are confirmed during field test.
     */
    val ALLOWLIST_PACKAGES = mapOf(
        "com.techlogix.mobilinkcustomer" to "jazzcash",
        "com.easypaisa.easypaisa" to "easypaisa",
        "com.sadapay.app" to "sadapay",
        "com.nayapay.app" to "nayapay",
        "com.meezan.mbl" to "bank_meezan",
        "com.hbl.android" to "bank_hbl"
    )

    /**
     * Hard-coded deny list: SMS and messaging apps (§7.1.2, §12.4).
     * Cannot be overridden by settings or user choice.
     */
    val DENIED_PACKAGES = setOf(
        "com.google.android.apps.messaging",
        "com.android.mms",
        "com.android.messaging",
        "com.samsung.android.messaging",
        "com.whatsapp",
        "com.whatsapp.w4b",
        "org.telegram.messenger",
        "com.facebook.orca",
        "com.viber.voip",
        "com.imo.android.imoim",
        "com.instagram.android",
        "com.Slack",
        "com.discord"
    )

    /**
     * Checks if a package is hard-denied or is the system default SMS app (§7.1.2).
     */
    fun isDenied(context: Context, packageName: String): Boolean {
        if (DENIED_PACKAGES.contains(packageName)) {
            return true
        }

        return try {
            val defaultSms = Telephony.Sms.getDefaultSmsPackage(context)
            defaultSms != null && defaultSms == packageName
        } catch (_: Exception) {
            false
        }
    }
}
