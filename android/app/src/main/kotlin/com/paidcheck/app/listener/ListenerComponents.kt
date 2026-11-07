package com.paidcheck.app.listener

import android.content.Context
import android.provider.Telephony
import com.paidcheck.app.DebugConfig
import com.paidcheck.app.bridge.PaidCheckChannel
import com.paidcheck.app.inbox.InboxStore

/**
 * Android wiring for the listener pipeline: SharedPreferences, assets, the
 * native inbox. Everything with logic lives in the pure classes it builds.
 */
object ListenerComponents {
    private const val RULES_ASSET = "flutter_assets/assets/rules/notification_rules.json"
    private const val GENERIC_ASSET = "flutter_assets/assets/rules/generic_rules.json"
    private const val LISTENER_PREFS = "paidcheck_listener"
    private const val PACKAGES_PREFS = "paidcheck_packages"

    @Volatile private var inbox: InboxStore? = null
    @Volatile private var pipeline: NotificationPipeline? = null

    fun inboxStore(context: Context): InboxStore =
        inbox ?: synchronized(this) {
            inbox ?: InboxStore(context.applicationContext).also { inbox = it }
        }

    /** Reads and parses the rule file. Debug builds add their own packages here. */
    fun loadRules(context: Context): NotificationRules {
        val json = context.applicationContext.assets.open(RULES_ASSET)
            .bufferedReader().use { it.readText() }
        return NotificationRules.parse(json, DebugConfig::injectDebugRules)
    }

    /** The generic fallback's vocabulary; without it the parser simply has no fallback. */
    private fun loadGeneric(context: Context): GenericExtractor? = try {
        val json = context.applicationContext.assets.open(GENERIC_ASSET).bufferedReader().use { it.readText() }
        GenericExtractor(GenericRules.parse(json))
    } catch (_: Exception) {
        null
    }

    fun pipeline(context: Context): NotificationPipeline =
        pipeline ?: synchronized(this) {
            pipeline ?: build(context.applicationContext).also { pipeline = it }
        }

    private fun build(context: Context): NotificationPipeline {
        val rules = loadRules(context)
        val policy = WalletPackagePolicy(
            rules = rules,
            enabledPackages = {
                context.getSharedPreferences(PACKAGES_PREFS, Context.MODE_PRIVATE)
                    .getStringSet("enabled_packages", null)
            },
            defaultSmsPackage = {
                try {
                    Telephony.Sms.getDefaultSmsPackage(context)
                } catch (_: Exception) {
                    null
                }
            },
            debugPackages = DebugConfig.DEBUG_ALLOWLIST.keys,
        )
        val parser = NotificationParser(
            rules,
            ParseErrorSink { pkg, length, mask ->
                // Package, length and format mask only (PRD 12.3).
                android.util.Log.w("PaidCheck", "no match pkg=$pkg len=$length mask=$mask")
            },
            generic = loadGeneric(context),
        )
        return NotificationPipeline(
            consent = SharedPrefsConsentStore(context),
            policy = policy,
            parser = parser,
            inbox = inboxStore(context),
            onRecorded = { now ->
                context.getSharedPreferences(LISTENER_PREFS, Context.MODE_PRIVATE)
                    .edit().putLong("last_payment_seen_at", now).apply()
                PaidCheckChannel.notifyInboxUpdated()
            },
        )
    }
}
