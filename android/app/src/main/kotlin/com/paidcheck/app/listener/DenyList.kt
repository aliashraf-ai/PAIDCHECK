package com.paidcheck.app.listener

/**
 * Hard-coded deny list: SMS and messaging apps (PRD 7.1 step 3, 12.4).
 *
 * Cannot be overridden by settings, user choice, or the allowlist. Pure
 * Kotlin: the default-SMS-app lookup is passed in so this is JVM-testable.
 */
object DenyList {
    val PACKAGES: Set<String> = setOf(
        // Named in the PRD
        "com.google.android.apps.messaging",
        "com.samsung.android.messaging",
        "com.whatsapp",
        "com.whatsapp.w4b",
        "org.telegram.messenger",
        "com.facebook.orca",
        "com.truecaller",
        // Other SMS / messaging apps
        "com.android.mms",
        "com.android.messaging",
        "com.viber.voip",
        "com.imo.android.imoim",
        "com.instagram.android",
        "com.Slack",
        "com.discord",
    )

    /**
     * @param defaultSmsPackage `Telephony.Sms.getDefaultSmsPackage(context)`, or null.
     */
    fun isDenied(packageName: String, defaultSmsPackage: String?): Boolean =
        packageName in PACKAGES || (defaultSmsPackage != null && defaultSmsPackage == packageName)
}
