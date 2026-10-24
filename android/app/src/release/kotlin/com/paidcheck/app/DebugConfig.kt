package com.paidcheck.app

import org.json.JSONObject

/**
 * Release configuration. Contains NO debug allowlists or rules (§16 M2.6, Acceptance e).
 */
object DebugConfig {
    val DEBUG_ALLOWLIST: Map<String, String> = emptyMap()
    const val IS_DEBUG: Boolean = false

    fun injectDebugRules(rulesJson: JSONObject) {
        // No-op in release builds
    }
}
