package com.paidcheck.app.listener

/** Decides whether a notification from [packageName] may be read at all. */
fun interface PackagePolicy {
    fun isAllowed(packageName: String): Boolean
}

/**
 * Wallet/bank packages only (PRD 7.1 steps 2-3, 7.2, 7.3).
 *
 * A package is allowed only if ALL of these hold, checked in this order:
 * 1. It is not on the [DenyList] (SMS, messaging and email apps, never overridable).
 * 2. It is a debug package, or it is named by the rule file (the allowlist).
 * 3. The owner has switched it on. No saved selection means nothing is on.
 *
 * There is no "verified rule" gate: a supported wallet with no verified rule is
 * still read, by the generic extractor, with amount and name only (see
 * [NotificationParser]).
 *
 * Because step 2 intersects with the rule file, a corrupted or hostile
 * "enabled packages" setting can never widen what is read.
 */
class WalletPackagePolicy(
    private val rules: NotificationRules,
    private val enabledPackages: () -> Set<String>?,
    private val defaultSmsPackage: () -> String?,
    private val debugPackages: Set<String> = emptySet(),
) : PackagePolicy {

    override fun isAllowed(packageName: String): Boolean {
        if (DenyList.isDenied(packageName, defaultSmsPackage())) return false
        if (packageName in debugPackages) return true
        if (packageName !in rules.walletPackages) return false
        return enabledPackages()?.contains(packageName) ?: false
    }
}
