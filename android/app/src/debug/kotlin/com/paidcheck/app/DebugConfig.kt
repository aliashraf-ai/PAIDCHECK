package com.paidcheck.app

import org.json.JSONArray
import org.json.JSONObject

/**
 * Debug configuration for development and manual testing (§16 M2.6).
 * Compiled ONLY in debug builds via the debug source set.
 */
object DebugConfig {
    val DEBUG_ALLOWLIST: Map<String, String> = mapOf(
        "com.paidcheck.app" to "simulator",
        "com.android.shell" to "shell"
    )

    const val IS_DEBUG: Boolean = true

    /** Debug builds may listen to packages whose rules are still PLACEHOLDER. */
    const val ALLOW_PLACEHOLDER_RULES: Boolean = true

    /**
     * Injects placeholder rules for debug packages (app itself and adb shell) (§16 M2.6b).
     */
    fun injectDebugRules(rulesJson: JSONObject) {
        val packagesObj = rulesJson.optJSONObject("packages") ?: return

        // Gather all existing rules from allowlisted candidate apps
        val debugRulesArray = JSONArray()
        val it = packagesObj.keys()
        while (it.hasNext()) {
            val pkg = it.next()
            if (pkg == "com.paidcheck.app" || pkg == "com.android.shell") continue
            val pkgObj = packagesObj.optJSONObject(pkg) ?: continue
            val pkgNetwork = pkgObj.optString("network", "unknown")
            val rules = pkgObj.optJSONArray("rules") ?: continue
            for (i in 0 until rules.length()) {
                val rule = rules.optJSONObject(i) ?: continue
                val ruleCopy = JSONObject(rule.toString())
                if (!ruleCopy.has("network")) {
                    ruleCopy.put("network", pkgNetwork)
                }
                debugRulesArray.put(ruleCopy)
            }
        }

        // Add com.paidcheck.app debug package
        val appDebugPkg = JSONObject().apply {
            put("network", "simulator")
            put("rules", debugRulesArray)
        }
        packagesObj.put("com.paidcheck.app", appDebugPkg)

        // Add com.android.shell debug package
        val shellDebugPkg = JSONObject().apply {
            put("network", "shell")
            put("rules", debugRulesArray)
        }
        packagesObj.put("com.android.shell", shellDebugPkg)
    }
}
