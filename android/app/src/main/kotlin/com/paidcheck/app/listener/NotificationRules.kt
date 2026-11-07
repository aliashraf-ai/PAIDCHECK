package com.paidcheck.app.listener

import org.json.JSONArray
import org.json.JSONObject

/**
 * The parsed, validated content of `notification_rules.json` (PRD 7.3).
 * Pure Kotlin + org.json: no Android types, so it runs in plain JVM tests.
 */
class NotificationRules private constructor(
    private val packages: Map<String, PackageRules>,
    /** Wallet/bank packages named by the rule file itself, before any debug injection. */
    val walletPackages: Set<String>,
) {
    class Rule(
        val id: String,
        val status: String,
        val mustContainAny: List<String>,
        val mustNotContainAny: List<String>,
        /** Null when the pattern was missing or failed to compile: the rule never fires. */
        val regex: Regex?,
        val network: String?,
        /** `credit` (default) reads a payment; `reject` recognises a notification that is not one. */
        val action: String = CREDIT,
    ) {
        /** Only VERIFIED rules ever run: anything else (or no status) is ignored. */
        val isVerified: Boolean get() = status == VERIFIED

        /** A reject rule only ever stops a notification being read; it never produces a payment. */
        val isReject: Boolean get() = action == REJECT
    }

    class PackageRules(val network: String, val rules: List<Rule>)

    fun forPackage(packageName: String): PackageRules? = packages[packageName]

    /** Network id for a wallet package, from the rule file. */
    fun networkOf(packageName: String): String? = packages[packageName]?.network

    /**
     * True if the package has at least one VERIFIED credit rule. It says how far
     * a reading can be trusted: a package with none is read only by the generic
     * extractor, with amount and name and never a TID. It is not a listening gate.
     * A verified reject rule alone does not count: it can never read a payment.
     */
    fun hasVerifiedRule(packageName: String): Boolean =
        packages[packageName]?.rules?.any { it.isVerified && !it.isReject } ?: false

    companion object {
        const val VERIFIED = "VERIFIED"
        const val CREDIT = "credit"
        const val REJECT = "reject"

        /**
         * @param debugInject debug-only hook that may add packages (the
         *   simulator's own package, `com.android.shell`). Wallet packages are
         *   captured *before* it runs, so debug packages never count as wallets.
         */
        fun parse(json: String, debugInject: (JSONObject) -> Unit = {}): NotificationRules {
            val root = JSONObject(json)
            val pkgs = root.optJSONObject("packages") ?: JSONObject()
            val wallets = buildSet { pkgs.keys().forEach { add(it) } }

            debugInject(root)

            val result = LinkedHashMap<String, PackageRules>()
            val all = root.optJSONObject("packages") ?: JSONObject()
            for (name in all.keys()) {
                val p = all.optJSONObject(name) ?: continue
                result[name] = PackageRules(
                    network = p.optString("network", "unknown"),
                    rules = rulesOf(p.optJSONArray("rules")),
                )
            }
            return NotificationRules(result, wallets)
        }

        private fun rulesOf(array: JSONArray?): List<Rule> {
            if (array == null) return emptyList()
            return (0 until array.length()).mapNotNull { i ->
                val r = array.optJSONObject(i) ?: return@mapNotNull null
                Rule(
                    id = r.optString("id", "rule_$i"),
                    status = r.optString("status", ""),
                    mustContainAny = strings(r.optJSONArray("must_contain_any")),
                    mustNotContainAny = strings(r.optJSONArray("must_not_contain_any")),
                    regex = compile(r.optString("pattern")),
                    network = r.optString("network").ifEmpty { null },
                    action = if (r.optString("action") == REJECT) REJECT else CREDIT,
                )
            }
        }

        private fun strings(a: JSONArray?): List<String> =
            if (a == null) emptyList()
            else (0 until a.length()).map { a.optString(it) }.filter { it.isNotEmpty() }

        private fun compile(pattern: String): Regex? {
            if (pattern.isEmpty()) return null
            // Java's flag syntax `(?i)` is applied as an option instead, so
            // the file stays portable to Dart's RegExp.
            val body = pattern.removePrefix("(?i)")
            return try {
                Regex(body, RegexOption.IGNORE_CASE)
            } catch (_: Exception) {
                null
            }
        }
    }
}
