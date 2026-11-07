package com.paidcheck.app.listener

/**
 * Turns an incoming-credit notification into amount, transaction ID, sender
 * name/digits and time (PRD 7.3). Rules are data, not code.
 *
 * Only VERIFIED rules run, then a generic extractor for what they do not know.
 * For a package with no verified rule at all the generic reading is amount and
 * sender name only: never a TID or account digits, so it can never be a
 * Verified match.
 *
 * Privacy (PRD 12.1, 12.3): the raw text exists only as a local variable
 * inside [parse]. Only captured groups leave. A miss reports the package
 * name, length and format mask to [errors], never the text.
 */
class NotificationParser(
    private val rules: NotificationRules,
    private val errors: ParseErrorSink = ParseErrorSink.None,
    /**
     * Asked last, only when no rule read the notification: a generic reading of
     * amount, sender name and, where the package has verified rules, TID and
     * digits. Null turns it off. Specific rules always win.
     */
    private val generic: GenericExtractor? = null,
) {
    /**
     * Returns the parsed credit, or null for anything that is not an incoming
     * credit (outgoing payments, OTPs, promos, balance alerts) or that nothing
     * reads. A verified reject rule that recognises the notification wins over
     * every credit rule; otherwise the first matching verified credit rule wins.
     */
    fun parse(packageName: String, title: String?, text: String?, postTime: Long = 0L): ParsedNotification? {
        val pkg = rules.forPackage(packageName) ?: return null

        val combined = combine(title, text)
        if (combined.isEmpty()) {
            errors.onParseMiss(packageName, 0, "")
            return null
        }

        // A known "not a credit" (an outgoing payment) is ignored on purpose: it is
        // not a format we failed to read, so it is not reported as a parse miss.
        if (rejectingRule(pkg, combined) != null) return null

        for (rule in pkg.rules) {
            if (rule.isReject || !rule.isVerified) continue
            val regex = rule.regex ?: continue
            if (!conditionsHold(rule, combined)) continue

            val match = regex.find(combined) ?: continue
            val amount = group(match, "amount") ?: continue

            return ParsedNotification(
                sourcePackage = packageName,
                network = rule.network ?: pkg.network,
                amountRaw = amount,
                transactionId = group(match, "tid"),
                senderName = group(match, "name"),
                senderDigits = group(match, "digits"),
                receivedAt = postTime,
                ruleId = rule.id,
            )
        }

        // No rule read it: the generic extractor, if there is one, gets the last word.
        val g = generic?.credit(combined)
        val genericAmount = g?.amountRaw
        if (g != null && genericAmount != null) {
            if (rules.hasVerifiedRule(packageName)) {
                // The package has verified formats; this is one they do not cover.
                return ParsedNotification(
                    sourcePackage = packageName,
                    network = g.network ?: pkg.network, // Raast or IBFT if named, else the app's own
                    amountRaw = genericAmount,
                    transactionId = g.transactionId,
                    senderName = g.senderName,
                    senderDigits = g.senderDigits,
                    receivedAt = postTime,
                    ruleId = GENERIC_RULE_ID,
                )
            }
            // No verified rule for this package: a guess at its format. Amount and
            // name only (a name is required), never a TID or account digits, so the
            // payment can match by amount and exact name but never as Verified.
            val name = g.senderName
            if (name != null) {
                return ParsedNotification(
                    sourcePackage = packageName,
                    network = pkg.network,
                    amountRaw = genericAmount,
                    transactionId = null,
                    senderName = name,
                    senderDigits = null,
                    receivedAt = postTime,
                    ruleId = GENERIC_RULE_ID,
                )
            }
        }

        errors.onParseMiss(packageName, combined.length, FormatMask.of(combined))
        return null
    }

    /**
     * The id of the verified reject rule that recognises this notification as
     * not a credit (for example an outgoing payment), or null. Reads nothing
     * beyond what [parse] reads and returns only a rule id.
     */
    fun rejectedBy(packageName: String, title: String?, text: String?): String? {
        val pkg = rules.forPackage(packageName) ?: return null
        val combined = combine(title, text)
        return if (combined.isEmpty()) null else rejectingRule(pkg, combined)
    }

    private fun combine(title: String?, text: String?): String =
        listOfNotNull(title?.trim(), text?.trim())
            .filter { it.isNotEmpty() }
            .joinToString(" ")

    private fun conditionsHold(rule: NotificationRules.Rule, combined: String): Boolean =
        (rule.mustContainAny.isEmpty() || rule.mustContainAny.any { combined.contains(it, ignoreCase = true) }) &&
            rule.mustNotContainAny.none { combined.contains(it, ignoreCase = true) }

    private fun rejectingRule(pkg: NotificationRules.PackageRules, combined: String): String? =
        pkg.rules.firstOrNull { rule ->
            rule.isReject && rule.isVerified && conditionsHold(rule, combined) &&
                rule.regex?.containsMatchIn(combined) == true
        }?.id

    companion object {
        /** The rule id of a payment read by the generic extractor. */
        const val GENERIC_RULE_ID = "generic_v1"
    }

    /** Java throws for a group the pattern doesn't define; Dart returns null. Match Dart. */
    private fun group(match: MatchResult, name: String): String? =
        try {
            match.groups[name]?.value
        } catch (_: IllegalArgumentException) {
            null
        }
}
