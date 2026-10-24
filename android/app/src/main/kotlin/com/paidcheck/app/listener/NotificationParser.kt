package com.paidcheck.app.listener

import android.content.Context
import com.paidcheck.app.DebugConfig
import org.json.JSONObject

/**
 * Result of successfully parsing an incoming payment notification.
 * Contains ONLY parsed fields; never raw text (§5, §12.1).
 */
data class ParsedNotification(
    val sourcePackage: String,
    val network: String,
    val amountRaw: String,
    val transactionId: String?,
    val senderName: String?,
    val senderDigits: String?,
    val receivedAt: Long,
    val ruleId: String
)

/**
 * Parses notification text against rule definitions (§7.3).
 * Rules are data, not code.
 *
 * Privacy (§12.1, §12.3):
 * - Raw notification text is discarded after parsing.
 * - NO Log.* calls containing notification content.
 * - Parse failures record only masked counters.
 */
class NotificationParser {

    private val rulesJson: JSONObject
    private var maskedErrorCount = 0

    constructor(rulesJsonString: String) {
        this.rulesJson = JSONObject(rulesJsonString)
        DebugConfig.injectDebugRules(this.rulesJson)
    }

    constructor(context: Context) {
        val assetManager = context.assets
        val content = assetManager.open("flutter_assets/assets/rules/notification_rules.json")
            .bufferedReader().use { it.readText() }
        this.rulesJson = JSONObject(content)
        DebugConfig.injectDebugRules(this.rulesJson)
    }

    fun getMaskedErrorCount(): Int = maskedErrorCount

    /**
     * Parse incoming notification title and text (§7.1.4).
     * Returns ParsedNotification if an incoming credit rule matches, null otherwise.
     */
    fun parse(packageName: String, title: String?, text: String?, postTime: Long = 0L): ParsedNotification? {
        val packagesObj = rulesJson.optJSONObject("packages") ?: return null
        val packageConfig = packagesObj.optJSONObject(packageName) ?: return null

        val network = packageConfig.optString("network", "unknown")
        val rulesArray = packageConfig.optJSONArray("rules") ?: return null

        val combinedText = buildString {
            if (!title.isNullOrBlank()) {
                append(title.trim()).append(" ")
            }
            if (!text.isNullOrBlank()) {
                append(text.trim())
            }
        }.trim()

        if (combinedText.isEmpty()) {
            maskedErrorCount++
            return null
        }

        // First matching rule wins (§7.3)
        for (i in 0 until rulesArray.length()) {
            val rule = rulesArray.optJSONObject(i) ?: continue

            // 1. Check must_contain_any
            val mustContain = rule.optJSONArray("must_contain_any")
            if (mustContain != null && mustContain.length() > 0) {
                var containsAny = false
                for (j in 0 until mustContain.length()) {
                    val term = mustContain.optString(j)
                    if (term.isNotEmpty() && combinedText.contains(term, ignoreCase = true)) {
                        containsAny = true
                        break
                    }
                }
                if (!containsAny) {
                    continue
                }
            }

            // 2. Check must_not_contain_any (e.g. outgoing, sent, OTP, balance alerts)
            val mustNotContain = rule.optJSONArray("must_not_contain_any")
            if (mustNotContain != null && mustNotContain.length() > 0) {
                var containsExcluded = false
                for (j in 0 until mustNotContain.length()) {
                    val term = mustNotContain.optString(j)
                    if (term.isNotEmpty() && combinedText.contains(term, ignoreCase = true)) {
                        containsExcluded = true
                        break
                    }
                }
                if (containsExcluded) {
                    continue
                }
            }

            // 3. Match regex pattern with named groups: amount, name, digits, tid
            val rawPattern = rule.optString("pattern")
            if (rawPattern.isEmpty()) continue

            val patternStr = if (rawPattern.startsWith("(?i)")) {
                rawPattern.substring(4)
            } else {
                rawPattern
            }

            try {
                val regex = Regex(patternStr, RegexOption.IGNORE_CASE)
                val match = regex.find(combinedText) ?: continue

                // "amount" group is required (§7.3)
                val amountStr = optGroup(match, "amount") ?: continue
                val tid = optGroup(match, "tid")
                val name = optGroup(match, "name")
                val digits = optGroup(match, "digits")
                val ruleId = rule.optString("id", "rule_$i")
                val effectiveNetwork = rule.optString("network", network)

                return ParsedNotification(
                    sourcePackage = packageName,
                    network = effectiveNetwork,
                    amountRaw = amountStr,
                    transactionId = tid,
                    senderName = name,
                    senderDigits = digits,
                    receivedAt = postTime,
                    ruleId = ruleId
                )
            } catch (_: Exception) {
                // Rule pattern failure - only masked error counter is incremented (§12.3)
                maskedErrorCount++
            }
        }

        // No rule matched (dropped silently, masked counter only per §7.3)
        maskedErrorCount++
        return null
    }

    private fun optGroup(match: MatchResult, groupName: String): String? {
        return try {
            match.groups[groupName]?.value
        } catch (_: IllegalArgumentException) {
            null
        }
    }
}
