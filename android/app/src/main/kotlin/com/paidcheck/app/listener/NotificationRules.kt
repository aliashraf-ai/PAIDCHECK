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
    ) {
        val isVerified: Boolean get() = status != PLACEHOLDER
    }

    class PackageRules(val network: String, val rules: List<Rule>)

    fun forPackage(packageName: String): PackageRules? = packages[packageName]

    /** Network id for a wallet package, from the rule file. */
    fun networkOf(packageName: String): String? = packages[packageName]?.network

    /**
     * True if at least one rule for the package is not `PLACEHOLDER`. Release
     * builds refuse to listen to packages that fail this (PRD 7.3 release gate).
     */
    fun hasVerifiedRule(packageName: String): Boolean =
        packages[packageName]?.rules?.any { it.isVerified } ?: false

    companion object {
        const val PLACEHOLDER = "PLACEHOLDER"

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
                    status = r.optString("status", PLACEHOLDER),
                    mustContainAny = strings(r.optJSONArray("must_contain_any")),
                    mustNotContainAny = strings(r.optJSONArray("must_not_contain_any")),
                    regex = compile(r.optString("pattern")),
                    network = r.optString("network").ifEmpty { null },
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
