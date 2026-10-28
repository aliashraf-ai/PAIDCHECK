package com.paidcheck.app.listener

import com.paidcheck.app.listener.TestSupport.OTHER_WALLET
import com.paidcheck.app.listener.TestSupport.WALLET
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

class NotificationRulesTest {

    @Test fun `wallet packages are exactly the ones in the rule file`() {
        val rules = TestSupport.rules()
        assertEquals(setOf(WALLET, OTHER_WALLET), rules.walletPackages)
        assertEquals("jazzcash", rules.networkOf(WALLET))
        assertNull(rules.networkOf("com.nobody"))
    }

    @Test fun `packages added by the debug hook are not wallets`() {
        val rules = TestSupport.rules {
            it.getJSONObject("packages").put(
                "com.android.shell",
                JSONObject().put("network", "shell").put("rules", JSONArray()),
            )
        }
        assertNotNull(rules.forPackage("com.android.shell"))
        assertFalse("com.android.shell" in rules.walletPackages)
    }

    @Test fun `only VERIFIED rules count for the release gate`() {
        val rules = TestSupport.rules()
        assertTrue(rules.hasVerifiedRule(WALLET))
        assertFalse(rules.hasVerifiedRule(OTHER_WALLET))
        assertFalse(rules.hasVerifiedRule("com.nobody"))
    }

    @Test fun `a rule with no status is treated as PLACEHOLDER`() {
        val json = """{"version":1,"packages":{"p":{"network":"n","rules":[{"id":"x","pattern":"(?<amount>\\d+)"}]}}}"""
        assertFalse(NotificationRules.parse(json).hasVerifiedRule("p"))
    }

    @Test fun `a broken pattern disables that rule instead of crashing`() {
        val json = """{"version":1,"packages":{"p":{"network":"n","rules":[{"id":"x","status":"VERIFIED","pattern":"(unclosed"}]}}}"""
        val rules = NotificationRules.parse(json)
        assertNull(rules.forPackage("p")!!.rules.single().regex)
        assertNull(NotificationParser(rules).parse("p", null, "anything 12"))
    }

    @Test fun `a missing packages object yields no wallets`() {
        assertTrue(NotificationRules.parse("""{"version":1}""").walletPackages.isEmpty())
    }

    /** The shipped rule file must stay parseable and every package must carry fixtures. */
    @Test fun `shipped rules parse and every package has positive and negative fixtures`() {
        val root = TestSupport.projectRoot()
        val rules = NotificationRules.parse(File(root, "assets/rules/notification_rules.json").readText())
        assertTrue(rules.walletPackages.isNotEmpty())

        val positives = mutableSetOf<String>()
        val negatives = mutableSetOf<String>()
        File(root, "test/fixtures/notifications").listFiles { _, n -> n.endsWith("_fixtures.json") }!!
            .forEach { f ->
                val arr = JSONArray(f.readText())
                for (i in 0 until arr.length()) {
                    val fx = arr.getJSONObject(i)
                    val into = if (fx.getJSONObject("expected").getBoolean("should_match")) positives else negatives
                    into += fx.getString("package")
                }
            }
        for (pkg in rules.walletPackages) {
            assertTrue("$pkg needs a positive fixture", pkg in positives)
            assertTrue("$pkg needs a negative fixture", pkg in negatives)
        }
    }

    /**
     * Manifest `<queries>` must list the allowlist, otherwise Android 11+ hides
     * the wallet apps from `installedPackages` (PRD 12.7). No QUERY_ALL_PACKAGES.
     */
    @Test fun `manifest queries match the allowlist exactly`() {
        val root = TestSupport.projectRoot()
        val rules = NotificationRules.parse(File(root, "assets/rules/notification_rules.json").readText())
        val manifest = File(root, "android/app/src/main/AndroidManifest.xml").readText()

        assertFalse("QUERY_ALL_PACKAGES is forbidden", manifest.contains("QUERY_ALL_PACKAGES"))
        // INTERNET is for the license server only (PRD 12.6): declared plainly, and every
        // other HTTPS host is cut off by the network security config (ML Kit telemetry).
        assertTrue(Regex("""android.permission.INTERNET"\s*/>""").containsMatchIn(manifest))
        assertTrue(Regex("""ACCESS_NETWORK_STATE"\s+tools:node="remove"""").containsMatchIn(manifest))
        assertTrue(manifest.contains("""android:networkSecurityConfig="@xml/network_security_config""""))
        val nsc = File(root, "android/app/src/main/res/xml/network_security_config.xml").readText()
        assertTrue(Regex("""<base-config[^>]*>\s*<trust-anchors\s*/>""").containsMatchIn(nsc))
        // Share intake (PRD 8.1): own task, not in Recents, image/* only, no storage permission.
        val share = Regex("""<activity[^>]*\.share\.ShareActivity.*?</activity>""", RegexOption.DOT_MATCHES_ALL)
            .find(manifest)?.value ?: error("ShareActivity is not declared")
        assertTrue(share.contains("""android:taskAffinity="""""))
        assertTrue(share.contains("""android:excludeFromRecents="true""""))
        assertTrue(share.contains("""android:launchMode="singleTask""""))
        assertTrue(share.contains("android.intent.action.SEND\"") && share.contains("SEND_MULTIPLE"))
        assertTrue(Regex("""mimeType="image/\*"""").findAll(share).count() == 2)
        assertFalse(manifest.contains("READ_EXTERNAL_STORAGE") || manifest.contains("READ_MEDIA_IMAGES"))
        val queried = Regex("""<package\s+android:name="([^"]+)"""")
            .findAll(manifest).map { it.groupValues[1] }.toSet()
        assertEquals(rules.walletPackages, queried)
    }
}
