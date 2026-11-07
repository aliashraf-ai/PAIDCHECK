package com.paidcheck.app.listener

/**
 * Hard-coded deny list: SMS, messaging and email apps (PRD 7.1 step 3, 12.4).
 *
 * Cannot be overridden by settings, user choice, the allowlist or the debug
 * packages: [WalletPackagePolicy] asks it first. Pure Kotlin: the default-SMS-app
 * lookup is passed in so this is JVM-testable.
 */
object DenyList {
    private val SMS_AND_MESSAGING: Set<String> = setOf(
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

    /** Mail can hold bank statements, OTPs and receipts: email apps are never read. */
    val EMAIL: Set<String> = setOf(
        "com.google.android.gm",
        "com.google.android.gm.lite",
        "com.microsoft.office.outlook",
        "com.yahoo.mobile.client.android.mail",
        "com.samsung.android.email.provider",
        "com.android.email",
        "com.fsck.k9",
        "com.readdle.spark",
        "ch.protonmail.android",
        "de.tutao.tutanota",
        "com.my.mail",
        "ru.yandex.mail",
        "me.bluemail.mail",
        "org.kman.AquaMail",
        "com.edison.android.edisonmail",
        "com.zoho.mail",
    )

    val PACKAGES: Set<String> = SMS_AND_MESSAGING + EMAIL

    /** Email apps not listed: a package name that says it is mail (`...email...`, or a part ending in `mail`). */
    private val EMAIL_NAME = Regex("""email|(^|\.)[a-z0-9_]*mail(\.|$)""", RegexOption.IGNORE_CASE)

    /** True for an email app, by list or by name. */
    fun isEmailApp(packageName: String): Boolean =
        packageName in EMAIL || EMAIL_NAME.containsMatchIn(packageName)

    /**
     * @param defaultSmsPackage `Telephony.Sms.getDefaultSmsPackage(context)`, or null.
     */
    fun isDenied(packageName: String, defaultSmsPackage: String?): Boolean =
        packageName in PACKAGES ||
            isEmailApp(packageName) ||
            (defaultSmsPackage != null && defaultSmsPackage == packageName)
}
