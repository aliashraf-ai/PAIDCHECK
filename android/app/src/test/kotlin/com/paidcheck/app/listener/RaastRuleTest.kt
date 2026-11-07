package com.paidcheck.app.listener

import com.paidcheck.app.listener.TestSupport.FakeConsent
import com.paidcheck.app.listener.TestSupport.FakeInbox
import com.paidcheck.app.listener.TestSupport.OTHER_WALLET
import com.paidcheck.app.listener.TestSupport.Probe
import com.paidcheck.app.listener.TestSupport.WALLET
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * The VERIFIED JazzCash Raast rule, on the shipped rule file. Every name,
 * number and TID here is fake; only the shape is a real notification.
 */
class RaastRuleTest {
    private val title = "Raast Incoming Payment"
    private val text =
        "Rs 5.0 received from Test Sender Name AC ***************123456789 " +
            "in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000001"

    /** A credit in a format no verified rule knows. */
    private val unknownFormat = "You have received Rs 1,500.00 from Ahmed Khan (03001234567). TID: ABC123456789"

    private fun shipped() = NotificationRules.parse(
        File(TestSupport.projectRoot(), "assets/rules/notification_rules.json").readText(),
    )

    private fun fields(p: ParsedNotification) =
        listOfNotNull(p.amountRaw, p.transactionId, p.senderName, p.senderDigits, p.network, p.ruleId)

    @Test fun `every supported wallet is listened to once enabled, verified rule or not, and the deny list still comes first`() {
        val rules = shipped()
        assertTrue(rules.hasVerifiedRule(WALLET))
        assertFalse(rules.hasVerifiedRule(OTHER_WALLET))

        val policy = WalletPackagePolicy(
            rules,
            enabledPackages = { rules.walletPackages },
            defaultSmsPackage = { null },
        )
        assertEquals(rules.walletPackages, rules.walletPackages.filter { policy.isAllowed(it) }.toSet())
        assertTrue(policy.isAllowed(WALLET))
        assertTrue(policy.isAllowed(OTHER_WALLET))

        // Not enabled by the owner, not a supported wallet, or on the deny list: never.
        val off = WalletPackagePolicy(rules, { setOf(WALLET) }, { null })
        assertFalse(off.isAllowed(OTHER_WALLET))
        assertFalse(policy.isAllowed("com.random.app"))
        assertFalse(policy.isAllowed("com.whatsapp"))
    }

    @Test fun `the Raast credit gives amount, sender name, TID, Raast, and digits from the sender account only`() {
        val parser = NotificationParser(shipped())
        for (t in listOf(title, null)) { // the title is not needed
            val p = parser.parse(WALLET, t, text, 1000L)
            assertNotNull(p)
            p!!
            assertEquals("jc_raast_incoming_v1", p.ruleId)
            assertEquals("raast", p.network)
            assertEquals("5.0", p.amountRaw)
            assertEquals("Test Sender Name", p.senderName)
            assertEquals("123456789", p.senderDigits)
            assertEquals("900000000001", p.transactionId)
            // The receiving account (03001112233) is in no field at all.
            assertTrue(fields(p).none { "001112233" in it })
        }
    }

    @Test fun `a format no verified rule knows is a miss without the fallback, and read by the generic extractor with it`() {
        val rules = shipped()
        val none = NotificationParser(rules)
        val generic = GenericExtractor(GenericRules.parse(File(TestSupport.projectRoot(), "assets/rules/generic_rules.json").readText()))
        val fallback = NotificationParser(rules, generic = generic)

        assertNull("no rule is invented for a format nobody verified", none.parse(WALLET, "JazzCash", unknownFormat))
        assertEquals("generic_v1", fallback.parse(WALLET, "JazzCash", unknownFormat)!!.ruleId)

        // An outgoing Raast payment, or a credit without the sender account, is read by no rule.
        val outgoing = "Rs 5.0 sent to Test Receiver AC ***************123456789 from your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000003"
        val noAccount = "Rs 5.0 received from Test Sender Name in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000004"
        assertNull(none.parse(WALLET, "Raast Outgoing Payment", outgoing))
        assertNull(none.parse(WALLET, title, noAccount))
        assertNull("the fallback rejects an outgoing payment too", fallback.parse(WALLET, "Raast Outgoing Payment", outgoing))
    }

    @Test fun `through the pipeline a release build records the Raast credit, and only after consent`() {
        val rules = shipped()
        val consent = FakeConsent()
        val inbox = FakeInbox()
        val pipeline = NotificationPipeline(
            consent = consent,
            policy = WalletPackagePolicy(rules, { setOf(WALLET) }, { null }),
            parser = NotificationParser(rules),
            inbox = inbox,
            onRecorded = {},
            clock = { 42L },
        )

        val probe = Probe(WALLET, text, title, postTime = 777L)
        assertFalse(pipeline.process(probe.notification))
        assertEquals("nothing is read before consent", 0, probe.readCalls)

        consent.set(true)
        assertTrue(pipeline.process(probe.notification))
        val p = inbox.stored.single()
        assertEquals(777L, p.receivedAt)
        assertEquals("raast", p.network)
        assertEquals("123456789", p.senderDigits)
        assertTrue(fields(p).none { "001112233" in it })
        assertEquals("ParsedNotification(redacted, rule=jc_raast_incoming_v1)", p.toString())
    }
}
