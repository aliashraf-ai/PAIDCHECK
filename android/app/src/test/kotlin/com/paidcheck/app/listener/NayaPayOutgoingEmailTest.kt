package com.paidcheck.app.listener

import com.paidcheck.app.listener.TestSupport.FakeConsent
import com.paidcheck.app.listener.TestSupport.FakeInbox
import com.paidcheck.app.listener.TestSupport.Probe
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * The verified NayaPay credit rule, the JazzCash outgoing reject rule and the
 * rule that email apps are never read, on the shipped rule file. Every name,
 * number and TID here is fake; only the shapes are real notifications.
 */
class NayaPayOutgoingEmailTest {
    private val jazz = TestSupport.WALLET
    private val naya = "com.nayapay.app"

    private val nayaTitle = "Cha-Ching! 🤑"
    private val nayaText = "Rs. 3 received from Test Sender Name. Just the kind of notification we like."

    private val outgoing =
        "RAAST Payment Rs. 3.0 successfully sent to Test Receiver AC ***************987654321. TID: 900000000005"
    private val raastCredit =
        "Rs 5.0 received from Test Sender Name AC ***************123456789 " +
            "in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000001"

    private fun shipped() = NotificationRules.parse(
        File(TestSupport.projectRoot(), "assets/rules/notification_rules.json").readText(),
    )

    @Test fun `a NayaPay credit gives amount and sender name only, on the NayaPay network`() {
        val parser = NotificationParser(shipped())

        val p = parser.parse(naya, nayaTitle, nayaText, 5L)!!
        assertEquals("np_incoming_v2", p.ruleId)
        assertEquals("nayapay", p.network)
        assertEquals("3", p.amountRaw)
        assertEquals("Test Sender Name", p.senderName)
        assertNull(p.transactionId)
        assertNull(p.senderDigits)

        // A name with a dot and hyphen, a thousands amount, no title and no tagline.
        val other = parser.parse(naya, null, "Rs. 1,250.50 received from Md. Test-Sender.")!!
        assertEquals("1,250.50", other.amountRaw)
        assertEquals("Md. Test-Sender", other.senderName)

        // Not credits, and no rule is invented for a format nobody verified.
        assertNull(parser.parse(naya, "NayaPay", "Rs. 3 sent to Test Receiver. Money well spent."))
        assertNull(parser.parse(naya, "NayaPay", "Your NayaPay login OTP is 5566"))
        assertNull(parser.parse(naya, "NayaPay", "Credited Rs 4,000.00 from Hamza Malik Reference: NP987654"))
    }

    @Test fun `every supported wallet is allowed once enabled, whatever rules it has`() {
        val rules = shipped()
        val policy = WalletPackagePolicy(rules, enabledPackages = { rules.walletPackages }, defaultSmsPackage = { null })
        assertEquals(rules.walletPackages, rules.walletPackages.filter { policy.isAllowed(it) }.toSet())
        assertTrue("every package in the file is a wallet: ${rules.walletPackages}", rules.walletPackages.size >= 6)
    }

    @Test fun `a JazzCash outgoing Raast payment is rejected as outgoing, not read and not a parse miss`() {
        val sink = CountingParseErrorSink()
        val parser = NotificationParser(shipped(), sink)

        assertNull(parser.parse(jazz, null, outgoing))
        assertEquals("jc_raast_outgoing_v1", parser.rejectedBy(jazz, null, outgoing))
        assertEquals("recognised as outgoing, so it is not a format we failed to read", 0, sink.count)

        // A format nobody has seen is still a miss, so the difference is real.
        assertNull(parser.parse(jazz, null, "JazzCash did something we have never seen"))
        assertEquals(1, sink.count)

        // A credit is not rejected; and when both phrases are present, the reject rule wins.
        assertNull(parser.rejectedBy(jazz, "Raast Incoming Payment", raastCredit))
        assertEquals("jc_raast_incoming_v1", parser.parse(jazz, "Raast Incoming Payment", raastCredit)!!.ruleId)
        assertNull(parser.parse(jazz, "Raast Incoming Payment", "$raastCredit $outgoing"))
    }

    @Test fun `a reject rule only runs when VERIFIED, and a verified one alone is not a verified credit rule`() {
        val json = """
            {"version":1,"packages":{"p":{"network":"n","rules":[
              {"id":"draft","status":"PLACEHOLDER","action":"reject","pattern":"(?i)never rejects"},
              {"id":"out","status":"VERIFIED","action":"reject","pattern":"(?i)successfully sent"},
              {"id":"in","status":"VERIFIED","pattern":"(?i)(?<amount>[\\d.]+) in"}
            ]},"q":{"network":"n","rules":[
              {"id":"out","status":"VERIFIED","action":"reject","pattern":"(?i)successfully sent"}
            ]}}}
        """.trimIndent()
        val rules = NotificationRules.parse(json)
        val parser = NotificationParser(rules)

        assertEquals("out", parser.rejectedBy("p", null, "5.0 in: successfully sent"))
        assertNull(parser.parse("p", null, "5.0 in: successfully sent"))
        assertNull("a rule that is not VERIFIED never runs, rejecting included", parser.rejectedBy("p", null, "5.0 in: never rejects"))
        assertEquals("5.0", parser.parse("p", null, "5.0 in: never rejects")!!.amountRaw)

        assertTrue(rules.hasVerifiedRule("p"))
        assertFalse("a reject rule can never read a payment", rules.hasVerifiedRule("q"))
    }

    @Test fun `email apps are denied by name and by list, and wallets are not`() {
        val listed = listOf(
            "com.google.android.gm",
            "com.microsoft.office.outlook",
            "com.yahoo.mobile.client.android.mail",
            "com.samsung.android.email.provider",
            "ch.protonmail.android",
            "org.kman.AquaMail",
        )
        val byName = listOf("com.some.newmail.app", "com.example.emailclient", "ru.example.mail")
        for (p in listed + byName) {
            assertTrue("$p is an email app", DenyList.isEmailApp(p))
            assertTrue("$p must be denied", DenyList.isDenied(p, null))
        }
        assertTrue(DenyList.EMAIL.containsAll(listed))

        val rules = shipped()
        for (pkg in rules.walletPackages) {
            assertFalse("$pkg is a wallet, not email", DenyList.isEmailApp(pkg))
        }
        assertFalse(DenyList.isEmailApp("com.techlogix.mobilinkcustomer"))
    }

    @Test fun `nothing from an email app is ever read, even enabled, even as a debug package`() {
        val rules = shipped()
        val consent = FakeConsent(true)
        val inbox = FakeInbox()
        val emailApps = listOf("com.google.android.gm", "com.some.newmail.app")
        for (pkg in emailApps) {
            val pipeline = NotificationPipeline(
                consent = consent,
                // The worst case: the owner "enabled" it and a debug build lists it.
                policy = WalletPackagePolicy(rules, { setOf(pkg) }, { null }, setOf(pkg)),
                parser = NotificationParser(rules),
                inbox = inbox,
                onRecorded = {},
                clock = { 42L },
            )
            val probe = Probe(pkg, raastCredit, "Raast Incoming Payment")
            assertFalse(pipeline.process(probe.notification))
            assertEquals("$pkg: the text must never be read", 0, probe.readCalls)
        }
        assertTrue(inbox.stored.isEmpty())
    }
}
