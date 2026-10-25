package com.paidcheck.app.listener

import com.paidcheck.app.listener.TestSupport.CREDIT_WITH_BALANCE
import com.paidcheck.app.listener.TestSupport.FakeConsent
import com.paidcheck.app.listener.TestSupport.FakeInbox
import com.paidcheck.app.listener.TestSupport.FakeMisses
import com.paidcheck.app.listener.TestSupport.OTHER_WALLET
import com.paidcheck.app.listener.TestSupport.Probe
import com.paidcheck.app.listener.TestSupport.WALLET
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** The listener decision pipeline, exercised with no Android (PRD 7.1). */
class NotificationPipelineTest {

    private val consent = FakeConsent()
    private val inbox = FakeInbox()
    private val misses = FakeMisses()
    private var recorded = 0
    private var enabled: Set<String>? = setOf(WALLET, OTHER_WALLET)
    private var defaultSms: String? = null

    private fun pipeline(
        allowPlaceholder: Boolean = false,
        debugPackages: Set<String> = emptySet(),
    ): NotificationPipeline {
        val rules = TestSupport.rules()
        return NotificationPipeline(
            consent = consent,
            policy = WalletPackagePolicy(
                rules, { enabled }, { defaultSms }, debugPackages, allowPlaceholder,
            ),
            parser = NotificationParser(rules, misses),
            inbox = inbox,
            onRecorded = { recorded++ },
            clock = { 42L },
        )
    }

    @Test fun `nothing is read before consent`() {
        val probe = Probe(WALLET, CREDIT_WITH_BALANCE)
        assertFalse(pipeline().process(probe.notification))
        assertEquals("text must not be read without consent", 0, probe.readCalls)
        assertTrue(inbox.stored.isEmpty())
        assertEquals(0, recorded)
    }

    @Test fun `with consent a verified wallet credit is recorded`() {
        consent.set(true)
        val probe = Probe(WALLET, CREDIT_WITH_BALANCE, postTime = 777L)
        assertTrue(pipeline().process(probe.notification))
        assertEquals(1, probe.readCalls)
        val p = inbox.stored.single()
        assertEquals("2,500", p.amountRaw)
        assertEquals("8T4K2M9QXL", p.transactionId)
        assertEquals("Ayesha Khan", p.senderName)
        assertEquals(777L, p.receivedAt)
        assertEquals("jazzcash", p.network)
        assertEquals(1, recorded)
    }

    @Test fun `a balance in the raw text never reaches storage`() {
        consent.set(true)
        pipeline().process(Probe(WALLET, CREDIT_WITH_BALANCE).notification)
        val p = inbox.stored.single()
        val everything = listOfNotNull(
            p.sourcePackage, p.network, p.amountRaw, p.transactionId,
            p.senderName, p.senderDigits, p.receivedAt.toString(), p.ruleId,
        ).joinToString("|")
        assertFalse(everything.contains("98,765"))
        assertFalse(everything.contains("98765"))
        assertFalse(everything.contains("Avl"))
        assertFalse(everything.contains("Bal"))
    }

    @Test fun `messaging and SMS apps are never read even with consent and a user selection`() {
        consent.set(true)
        enabled = DenyList.PACKAGES + WALLET
        for (pkg in DenyList.PACKAGES) {
            val probe = Probe(pkg, CREDIT_WITH_BALANCE)
            assertFalse("$pkg must be denied", pipeline().process(probe.notification))
            assertEquals("$pkg must not be read", 0, probe.readCalls)
        }
        assertTrue(inbox.stored.isEmpty())
    }

    @Test fun `the default SMS app is denied whatever it is`() {
        consent.set(true)
        defaultSms = "com.vendor.sms"
        enabled = setOf("com.vendor.sms")
        val probe = Probe("com.vendor.sms", CREDIT_WITH_BALANCE)
        assertFalse(pipeline().process(probe.notification))
        assertEquals(0, probe.readCalls)
    }

    @Test fun `an unknown package is ignored even if the user setting names it`() {
        consent.set(true)
        enabled = setOf("com.random.app")
        val probe = Probe("com.random.app", CREDIT_WITH_BALANCE)
        assertFalse(pipeline().process(probe.notification))
        assertEquals(0, probe.readCalls)
    }

    @Test fun `no saved selection means nothing is listened to`() {
        consent.set(true)
        enabled = null
        assertFalse(pipeline().process(Probe(WALLET, CREDIT_WITH_BALANCE).notification))
    }

    @Test fun `a package the owner switched off is ignored`() {
        consent.set(true)
        enabled = setOf(OTHER_WALLET)
        assertFalse(pipeline().process(Probe(WALLET, CREDIT_WITH_BALANCE).notification))
    }

    @Test fun `release gate - a package with only PLACEHOLDER rules is not listened to`() {
        consent.set(true)
        val probe = Probe(OTHER_WALLET, "You have received Rs 500 from Sana")
        assertFalse(pipeline(allowPlaceholder = false).process(probe.notification))
        assertEquals(0, probe.readCalls)
    }

    @Test fun `debug builds may listen to PLACEHOLDER packages`() {
        consent.set(true)
        val probe = Probe(OTHER_WALLET, "You have received Rs 500 from Sana")
        assertTrue(pipeline(allowPlaceholder = true).process(probe.notification))
    }

    @Test fun `outgoing payments, OTPs and non-credits are not recorded`() {
        consent.set(true)
        val texts = listOf(
            "You have sent Rs 500 to Ali. TID ABC123",
            "Your OTP is 123456. Do not share. received",
            "Hot offer! Get 10% cashback this Eid",
        )
        for (t in texts) assertFalse(t, pipeline().process(Probe(WALLET, t).notification))
        assertTrue(inbox.stored.isEmpty())
    }

    @Test fun `consent can be withdrawn`() {
        consent.set(true)
        assertTrue(pipeline().process(Probe(WALLET, CREDIT_WITH_BALANCE).notification))
        consent.set(false)
        val probe = Probe(WALLET, CREDIT_WITH_BALANCE)
        assertFalse(pipeline().process(probe.notification))
        assertEquals(0, probe.readCalls)
    }

    @Test fun `a parse miss reports only package, length and a content-free mask`() {
        consent.set(true)
        val secret = "Dear Ayesha Khan your balance is Rs 98,765.43 ref SECRET99"
        pipeline().process(Probe(WALLET, secret).notification)
        val (pkg, length, mask) = misses.misses.single()
        assertEquals(WALLET, pkg)
        assertEquals(secret.length, length)
        assertTrue("mask has no real characters: $mask", mask.all { it in "Aa9 ,.:-" })
        assertFalse(mask.contains("Ayesha"))
        assertFalse(mask.contains("SECRET"))
        assertFalse(mask.contains("98"))
    }

    @Test fun `PostedNotification, NotificationText and ParsedNotification never print their content`() {
        val posted = Probe(WALLET, CREDIT_WITH_BALANCE).notification
        val text = NotificationText("Ayesha", CREDIT_WITH_BALANCE, null, null)
        val parsed = ParsedNotification(WALLET, "jazzcash", "2,500", "TIDSECRET", "ayesha", null, 1, "r")
        for (s in listOf(posted.toString(), text.toString(), parsed.toString())) {
            assertFalse(s.contains("2,500"))
            assertFalse(s.contains("TIDSECRET"))
            assertFalse(s.contains("ayesha", ignoreCase = true))
            assertFalse(s.contains("98,765"))
        }
    }

    @Test fun `big text wins over text, and text lines are the fallback`() {
        val n1 = NotificationText("t", "short", "long body", listOf("l1"))
        val n2 = NotificationText("t", null, null, listOf("l1", "l2"))
        val n3 = NotificationText("t", " ", null, null)
        assertEquals("long body", n1.body())
        assertEquals("l1 l2", n2.body())
        assertNull(n3.body())
    }
}
