package com.paidcheck.app.listener

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class DenyListAndMaskTest {

    /** The PRD 7.1 step 3 list. It may grow; it must never lose one of these. */
    private val prdDenied = listOf(
        "com.google.android.apps.messaging",
        "com.samsung.android.messaging",
        "com.whatsapp",
        "com.whatsapp.w4b",
        "org.telegram.messenger",
        "com.facebook.orca",
        "com.truecaller",
    )

    @Test fun `every package the PRD names is denied`() {
        for (p in prdDenied) assertTrue("$p must be denied", DenyList.isDenied(p, null))
    }

    @Test fun `the default SMS app is denied, wallets are not`() {
        assertTrue(DenyList.isDenied("com.oem.sms", "com.oem.sms"))
        assertFalse(DenyList.isDenied("com.oem.sms", "com.other"))
        assertFalse(DenyList.isDenied("com.techlogix.mobilinkcustomer", null))
    }

    @Test fun `no wallet in the shipped rules is also on the deny list`() {
        val json = java.io.File(TestSupport.projectRoot(), "assets/rules/notification_rules.json").readText()
        for (pkg in NotificationRules.parse(json).walletPackages) {
            assertFalse("$pkg is both a wallet and denied", DenyList.isDenied(pkg, null))
        }
    }

    @Test fun `mask keeps shape and drops content`() {
        assertEquals("Aaaa Aa 9,999", FormatMask.of("Rabc Xy 4,512"))
        assertEquals("Aa 9,999.99 aaaaaaaa", FormatMask.of("Rs 1,500.00 received"))
    }

    @Test fun `mask never contains a letter or digit from the input`() {
        val mask = FormatMask.of("Ayesha Khan balance 98765 TID 8T4K2M9QXL")
        assertTrue(mask.all { it == 'A' || it == 'a' || it == '9' || it == ' ' })
    }

    @Test fun `mask is capped`() {
        assertEquals(FormatMask.MAX, FormatMask.of("x".repeat(500)).length)
        assertEquals("", FormatMask.of(""))
    }

    @Test fun `counting sink counts misses`() {
        val sink = CountingParseErrorSink()
        val parser = NotificationParser(TestSupport.rules(), sink)
        parser.parse(TestSupport.WALLET, null, "nothing to see here")
        parser.parse(TestSupport.WALLET, null, "")
        assertEquals(2, sink.count)
    }

    @Test fun `unknown package is not a miss and reports nothing`() {
        val sink = CountingParseErrorSink()
        NotificationParser(TestSupport.rules(), sink).parse("com.nobody", "t", "received Rs 5")
        assertEquals(0, sink.count)
    }
}
