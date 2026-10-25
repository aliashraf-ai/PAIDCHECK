package com.paidcheck.app.listener

/**
 * Turns an incoming-credit notification into amount, transaction ID, sender
 * name/digits and time (PRD 7.3). Rules are data, not code.
 *
 * Privacy (PRD 12.1, 12.3): the raw text exists only as a local variable
 * inside [parse]. Only captured groups leave. A miss reports the package
 * name, length and format mask to [errors], never the text.
 */
class NotificationParser(
    private val rules: NotificationRules,
    private val errors: ParseErrorSink = ParseErrorSink.None,
) {
    /**
     * Returns the parsed credit, or null for anything that is not an incoming
     * credit (outgoing payments, OTPs, promos, balance alerts) or that matches
     * no rule. First matching rule wins.
     */
    fun parse(packageName: String, title: String?, text: String?, postTime: Long = 0L): ParsedNotification? {
        val pkg = rules.forPackage(packageName) ?: return null

        val combined = listOfNotNull(title?.trim(), text?.trim())
            .filter { it.isNotEmpty() }
            .joinToString(" ")
        if (combined.isEmpty()) {
            errors.onParseMiss(packageName, 0, "")
            return null
        }

        for (rule in pkg.rules) {
            val regex = rule.regex ?: continue
            if (rule.mustContainAny.isNotEmpty() &&
                rule.mustContainAny.none { combined.contains(it, ignoreCase = true) }
            ) continue
            if (rule.mustNotContainAny.any { combined.contains(it, ignoreCase = true) }) continue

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

        errors.onParseMiss(packageName, combined.length, FormatMask.of(combined))
        return null
    }

    /** Java throws for a group the pattern doesn't define; Dart returns null. Match Dart. */
    private fun group(match: MatchResult, name: String): String? =
        try {
            match.groups[name]?.value
        } catch (_: IllegalArgumentException) {
            null
        }
}
