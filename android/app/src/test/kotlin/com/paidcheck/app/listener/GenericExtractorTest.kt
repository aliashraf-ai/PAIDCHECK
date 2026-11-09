package com.paidcheck.app.listener

import com.paidcheck.app.listener.TestSupport.FakeConsent
import com.paidcheck.app.listener.TestSupport.FakeInbox
import com.paidcheck.app.listener.TestSupport.Probe
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * The generic fallback on the notification side, on the shipped rule files and
 * the same fixtures the Dart twin runs. Every name, number and TID is fake; only
 * the shapes are real notifications.
 */
class GenericExtractorTest {
    private val root = TestSupport.projectRoot()
    private val jazz = TestSupport.WALLET
    private val easypaisa = TestSupport.OTHER_WALLET

    private val rules = NotificationRules.parse(File(root, "assets/rules/notification_rules.json").readText())
    private val generic = GenericExtractor(GenericRules.parse(File(root, "assets/rules/generic_rules.json").readText()))

    /** What a release build runs: verified rules, then the fallback. */
    private val release = NotificationParser(rules, generic = generic)

    private fun fixtures(): List<JSONObject> {
        val array = JSONArray(File(root, "test/fixtures/generic/generic_fixtures.json").readText())
        return (0 until array.length()).map { array.getJSONObject(it) }
    }

    private fun str(o: JSONObject, key: String): String? = if (o.isNull(key)) null else o.getString(key)

    @Test fun `the real Raast and NayaPay shapes and five invented formats read the same on the native side, and specific rules win`() {
        var credits = 0
        var rejects = 0
        for (f in fixtures()) {
            val id = f.getString("id")
            val pkg = f.getString("package")
            val expected = f.getJSONObject("expected")
            val parsed = release.parse(pkg, str(f, "title"), f.getString("text"), 1L)

            if (!expected.getBoolean("credit")) {
                rejects++
                assertNull("$id must not be recorded", parsed)
                continue
            }
            credits++

            val named = expected.has("name") && !expected.isNull("name")
            if (!rules.hasVerifiedRule(pkg)) {
                // No verified rule for this package: amount and sender name only, never a TID or
                // account digits, on the app's own network. No name means no payment.
                if (!named) {
                    assertNull("$id: an unverified package needs a name", parsed)
                    continue
                }
                assertNotNull("$id should be read as a payment", parsed)
                parsed!!
                assertEquals("$id rule", NotificationParser.GENERIC_RULE_ID, parsed.ruleId)
                assertEquals("$id amount", expected.getString("amount"), parsed.amountRaw)
                assertEquals("$id name", str(expected, "name"), parsed.senderName)
                assertNull("$id: never a TID here", parsed.transactionId)
                assertNull("$id: never account digits here", parsed.senderDigits)
                assertEquals("$id network", rules.networkOf(pkg), parsed.network)
                continue
            }

            assertNotNull("$id should be read as a payment", parsed)
            parsed!!
            // A verified rule, where there is one, wins over the generic reading.
            assertEquals("$id rule", f.optString("verified_rule").ifEmpty { NotificationParser.GENERIC_RULE_ID }, parsed.ruleId)
            assertEquals("$id amount", expected.getString("amount"), parsed.amountRaw)
            if (expected.has("name")) assertEquals("$id name", str(expected, "name"), parsed.senderName)
            if (expected.has("tid")) assertEquals("$id tid", str(expected, "tid"), parsed.transactionId)
            if (expected.has("digits")) assertEquals("$id digits", str(expected, "digits"), parsed.senderDigits)
            // Raast or IBFT if the text names it, else the app's own network.
            assertEquals("$id network", str(expected, "network") ?: rules.networkOf(pkg), parsed.network)
            val absent = expected.optJSONArray("absent")
            for (a in 0 until (absent?.length() ?: 0)) {
                val value = when (val key = absent!!.getString(a)) {
                    "tid" -> parsed.transactionId
                    "digits" -> parsed.senderDigits
                    "name" -> parsed.senderName
                    else -> error("unknown absent key $key in $id")
                }
                assertNull("$id: ${absent.getString(a)} must be absent", value)
            }
            // The owner's own account is in no field.
            val fields = listOfNotNull(parsed.amountRaw, parsed.senderName, parsed.senderDigits, parsed.transactionId)
            assertFalse(id, fields.any { "001112233" in it || it == "9999" })
        }
        assertTrue(credits >= 7)
        assertTrue(rejects >= 9)

        // Same rules as Dart: direction, ambiguity and the shape of each field.
        assertFalse(generic.isIncoming("Rs 5 sent to Test Receiver, received nothing"))
        assertTrue(generic.isIncoming("You got Rs 5 from Test Name"))
        assertEquals("5", generic.fields("Rs 5 and Rs. 5.0 and PKR 5.00").amountRaw)
        assertNull(generic.fields("Rs 5 and Rs 6").amountRaw)
        assertNull(generic.fields("TID: ABCDEFGH").transactionId)
        assertNull(generic.fields("TID: 12345").transactionId)
        assertEquals("998877", generic.fields("Trx. ID 998877").transactionId)
        assertNull(generic.fields("invoice 123456789 Rs 5").transactionId)
        assertEquals("Test Name", generic.fields("from Test Name in your account").senderName)
        assertEquals("Test Name", generic.fields("from Test Name Rs 5").senderName)
        assertNull(generic.fields("from test name").senderName)
        assertNull(generic.fields("Received from Ali123 Khan").senderName)
        assertEquals("Test Payer Name", generic.fields("Source Acc. Title: Test Payer Name\nRaast ID: 800000000009").senderName)

        // With the fallback off, an unknown format is just a miss.
        assertNull(NotificationParser(rules).parse(TestSupport.WALLET, null, "You got Rs. 750 from Test Sender Name"))
    }

    @Test fun `the fallback runs through the pipeline, every wallet is read, the generic reading stays amount and name for unverified ones, email stays unread`() {
        val consent = FakeConsent(true)
        val inbox = FakeInbox()
        fun pipeline(enabled: Set<String>, debug: Set<String> = emptySet()) =
            NotificationPipeline(
                consent = consent,
                policy = WalletPackagePolicy(rules, { enabled }, { null }, debug),
                parser = NotificationParser(rules, generic = generic),
                inbox = inbox,
                onRecorded = {},
                clock = { 42L },
            )

        // A JazzCash wallet-to-wallet credit no verified rule knows: read on the app's own network, TID kept
        // because the package has verified rules.
        val unknown = Probe(jazz, "You got Rs. 750 from Test Sender Name. TID: JC20261028A", "JazzCash", postTime = 777L)
        assertTrue(pipeline(setOf(jazz)).process(unknown.notification))
        val p = inbox.stored.single()
        assertEquals(
            listOf("generic_v1", "jazzcash", "750", "Test Sender Name", null, "JC20261028A", 777L),
            listOf(p.ruleId, p.network, p.amountRaw, p.senderName, p.senderDigits, p.transactionId, p.receivedAt),
        )

        // The verified Raast rule still wins and takes only the sender's account digits.
        val raast = Probe(
            jazz,
            "Rs 5.0 received from Test Sender Name AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000001",
            "Raast Incoming Payment",
        )
        assertTrue(pipeline(setOf(jazz)).process(raast.notification))
        val r = inbox.stored.last()
        assertEquals(listOf("jc_raast_incoming_v1", "raast", "123456789"), listOf(r.ruleId, r.network, r.senderDigits))
        assertTrue(listOfNotNull(r.amountRaw, r.senderName, r.senderDigits, r.transactionId).none { "001112233" in it })

        // A wallet with no verified rule is read too, in release, but only as amount and name: the TID and the
        // masked account in the text are dropped, so it can never be a Verified match.
        val ep = Probe(
            easypaisa,
            "You have received Rs 2,500 from Test Sender Name AC ***5566. TID: ABC1234567",
            "Easypaisa",
        )
        assertTrue(pipeline(setOf(easypaisa)).process(ep.notification))
        assertEquals(1, ep.readCalls)
        val e = inbox.stored.last()
        assertEquals(
            listOf("generic_v1", "easypaisa", "2,500", "Test Sender Name", null, null),
            listOf(e.ruleId, e.network, e.amountRaw, e.senderName, e.transactionId, e.senderDigits),
        )
        // ...and without a name there is nothing to record, even with a TID.
        val noName = Probe(easypaisa, "Credited Rs 900. TID: ABC1234567", "Easypaisa")
        val before = inbox.stored.size
        assertFalse(pipeline(setOf(easypaisa)).process(noName.notification))
        assertEquals(before, inbox.stored.size)

        // Email apps are never read, whatever the fallback could do with their text.
        for (mail in listOf("com.google.android.gm", "com.some.newmail.app")) {
            val probe = Probe(mail, "Rs 5 received from Test Sender Name. TID: 900000000001", "Raast Incoming Payment")
            assertFalse(pipeline(setOf(mail), setOf(mail)).process(probe.notification))
            assertEquals("$mail: the text must never be read", 0, probe.readCalls)
        }
        assertEquals(before, inbox.stored.size)
    }

    @Test fun `phrase-based direction reads the name and amount in either order, drops outgoing and balance statements, and still reads a mention of balance`() {
        fun incoming(text: String, amount: String, name: String) {
            val g = generic.credit(text)
            assertNotNull(text, g)
            assertEquals(text, listOf(amount, name), listOf(g!!.amountRaw, g.senderName))
        }
        // Both NayaPay templates (title first) and the JazzCash Raast shape.
        incoming("Cha-Ching! 🤑 Rs. 3 received from Test Payer Name. Just the kind of notification we like.", "3", "Test Payer Name")
        incoming("Cha-Ching! 🤑 Test Payer Name sent you Rs. 2. Go ahead, check that balance.", "2", "Test Payer Name")
        incoming(
            "Raast Incoming Payment Rs 5.0 received from Test Payer Name AC ***************123456789 in your JazzCash Mobile Account:03001112233 via Raast. TID: 900000000001",
            "5.0", "Test Payer Name",
        )
        incoming("You got Rs 750 from Test Payer Name", "750", "Test Payer Name")
        incoming("You've got Rs. 40 from Test Payer Name.", "40", "Test Payer Name")
        incoming("Rs 900 has been credited to your account from Test Payer Name. Ref: 12345678", "900", "Test Payer Name")
        incoming("Test Payer Name has sent you Rs 15", "15", "Test Payer Name")
        incoming("Test Payer Name paid you Rs 15.50", "15.50", "Test Payer Name")
        incoming("PKR 1,200 Test Payer Name sent you", "1,200", "Test Payer Name")
        incoming("Cha-Ching! Test Payer Name sent you Rs 2", "2", "Test Payer Name")
        incoming("Cha-Ching! Test Sender Name sent you Rs 2", "2", "Test Sender Name")
        incoming("Hi.\nTest Payer Name sent you Rs 2", "2", "Test Payer Name")
        assertNull(generic.credit("sent you Rs 5"))
        assertNull(generic.credit("test payer name sent you Rs 5"))
        assertNull(generic.credit("Rs 5 from Test Payer Name sent you Rs 6"))

        for (s in listOf(
            "You sent Rs 5 to Test Payer Name",
            "You have sent Rs 5 to Test Payer Name",
            "Rs 5 paid to Test Shop",
            "You have paid Rs 5 to Test Shop. Ref: 12345678",
            "Rs 200 debited from your account. Ref: 12345678",
            "Rs 3 transferred to Test Payer Name",
            "RAAST Payment Rs. 3.0 successfully sent to Test Payer Name",
            "Your OTP is 123456 for Rs 500 you received from Test Payer Name",
            "Your bill of Rs 1,200 has been received. Ref: 12345678",
            "Rs 5 received from Test Payer Name. Your balance is Rs 9,000.",
            "Test Payer Name sent you Rs 10. Available balance: Rs 9,000",
            "Rs 5 received from Test Payer Name. Current balance Rs 9,000",
        )) {
            assertFalse(s, generic.isIncoming(s))
            assertNull(s, generic.credit(s))
        }
        incoming("Test Payer Name sent you Rs 10. Check your balance in the app.", "10", "Test Payer Name")
        incoming("Rs 10 received from Test Payer Name. Go ahead, check that balance.", "10", "Test Payer Name")

        // Through the pipeline: the second NayaPay template is recorded as amount and name; Gmail never is.
        val nayapay = "com.nayapay.app"
        val inbox = FakeInbox()
        fun pipeline() = NotificationPipeline(
            consent = FakeConsent(true),
            policy = WalletPackagePolicy(rules, { setOf(nayapay, "com.google.android.gm") }, { null }, emptySet()),
            parser = NotificationParser(rules, generic = generic),
            inbox = inbox,
            onRecorded = {},
            clock = { 42L },
        )
        val text = "Test Payer Name sent you Rs. 2. Go ahead, check that balance."
        assertTrue(pipeline().process(Probe(nayapay, text, "Cha-Ching! 🤑", postTime = 555L).notification))
        val p = inbox.stored.single()
        assertEquals(
            listOf("generic_v1", "nayapay", "2", "Test Payer Name", null, null, 555L),
            listOf(p.ruleId, p.network, p.amountRaw, p.senderName, p.senderDigits, p.transactionId, p.receivedAt),
        )
        val mail = Probe("com.google.android.gm", text, "Cha-Ching! 🤑")
        assertFalse(pipeline().process(mail.notification))
        assertEquals("email text must never be read", 0, mail.readCalls)
        assertEquals(1, inbox.stored.size)
    }
}