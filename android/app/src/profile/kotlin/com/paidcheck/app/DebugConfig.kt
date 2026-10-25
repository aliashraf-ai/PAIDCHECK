package com.paidcheck.app

import org.json.JSONObject

/**
 * Profile configuration. Contains NO debug allowlists or rules (§16 M2.6, Acceptance e).
 */
object DebugConfig {
    val DEBUG_ALLOWLIST: Map<String, String> = emptyMap()
    const val IS_DEBUG: Boolean = false

    /** Release gate (PRD 7.3): packages whose rules are all PLACEHOLDER are not listened to. */
    const val ALLOW_PLACEHOLDER_RULES: Boolean = false

    fun injectDebugRules(rulesJson: JSONObject) {
        // No-op in profile builds
    }
}
