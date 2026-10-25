package com.paidcheck.app.listener

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Test
import java.io.File

/**
 * The native inbox must only be able to hold parsed fields (PRD 5, 12.1).
 * This pins the CREATE TABLE column list: adding a column that could carry
 * raw text or a balance fails the build.
 */
class InboxSchemaTest {

    private val source = File(
        TestSupport.projectRoot(),
        "android/app/src/main/kotlin/com/paidcheck/app/inbox/InboxStore.kt",
    ).readText()

    private fun columns(): List<String> {
        val body = Regex("""CREATE TABLE \$\w+ \((.*?)\)\s*""", RegexOption.DOT_MATCHES_ALL)
            .find(source)!!.groupValues[1]
        return body.lines().map { it.trim() }.filter { it.isNotEmpty() }.map { it.substringBefore(' ') }
    }

    @Test fun `inbox table holds exactly the parsed fields`() {
        assertEquals(
            listOf(
                "id", "source_package", "network", "amount_raw", "transaction_id",
                "sender_name", "sender_digits", "received_at", "rule_id", "inserted_at",
            ),
            columns(),
        )
    }

    @Test fun `no column could carry raw text or a balance`() {
        val forbidden = listOf("text", "body", "title", "raw", "message", "balance", "content", "extras")
        for (c in columns()) {
            // amount_raw is the *captured amount group*, not the notification text.
            if (c == "amount_raw") continue
            for (f in forbidden) assertFalse("column '$c' looks like it can hold '$f'", c.contains(f))
        }
    }

    @Test fun `the store inserts only ParsedNotification fields`() {
        assertFalse(source.contains("PostedNotification"))
        assertFalse(source.contains("NotificationText"))
    }
}
