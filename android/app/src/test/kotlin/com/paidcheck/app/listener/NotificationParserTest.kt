package com.paidcheck.app.listener

import org.json.JSONArray
import org.junit.Assert.*
import org.junit.Before
import org.junit.Test
import java.io.File

/**
 * Unit tests for Kotlin NotificationParser against all fixtures (§15.1).
 */
class NotificationParserTest {

    private lateinit var parser: NotificationParser
    private val projectRoot = findProjectRoot()

    @Before
    fun setUp() {
        val rulesFile = File(projectRoot, "assets/rules/notification_rules.json")
        assertTrue("Rules file must exist at ${rulesFile.absolutePath}", rulesFile.exists())
        val rulesJson = rulesFile.readText()
        parser = NotificationParser(NotificationRules.parse(rulesJson))
    }

    @Test
    fun testAllNotificationFixtures() {
        val fixturesDir = File(projectRoot, "test/fixtures/notifications")
        assertTrue("Fixtures dir must exist at ${fixturesDir.absolutePath}", fixturesDir.exists())

        val fixtureFiles = fixturesDir.listFiles { _, name -> name.endsWith("_fixtures.json") }
            ?: emptyArray()
        assertTrue("At least one fixture file must exist", fixtureFiles.isNotEmpty())

        var totalPositive = 0
        var totalNegative = 0

        for (file in fixtureFiles) {
            val content = file.readText()
            val array = JSONArray(content)

            for (i in 0 until array.length()) {
                val fixture = array.getJSONObject(i)
                val id = fixture.getString("id")
                val pkg = fixture.getString("package")
                val title = if (fixture.has("title") && !fixture.isNull("title")) fixture.getString("title") else null
                val text = fixture.getString("text")
                val expected = fixture.getJSONObject("expected")
                val shouldMatch = expected.getBoolean("should_match")

                val result = parser.parse(pkg, title, text, 1000L)
                // Same strictness as the Dart test: only fixtures that name a reject rule are rejected by one.
                assertEquals(
                    "Reject rule mismatch for $id",
                    expected.optString("rejected_by").ifEmpty { null },
                    parser.rejectedBy(pkg, title, text),
                )

                if (shouldMatch) {
                    totalPositive++
                    if (result == null) {
                        System.err.println("FAILED FIXTURE: id=$id, pkg=$pkg, title=$title, text=$text")
                    }
                    assertNotNull("Fixture $id (${file.name}) should match but returned null", result)
                    assertEquals("Rule ID mismatch for $id", expected.getString("rule_id"), result!!.ruleId)
                    assertEquals("Amount mismatch for $id", expected.getString("amount"), result.amountRaw)
                    if (expected.has("name") && !expected.isNull("name")) {
                        assertEquals("Name mismatch for $id", expected.getString("name"), result.senderName)
                    }
                    if (expected.has("tid") && !expected.isNull("tid")) {
                        assertEquals("TID mismatch for $id", expected.getString("tid"), result.transactionId)
                    }
                    if (expected.has("digits") && !expected.isNull("digits")) {
                        assertEquals("Digits mismatch for $id", expected.getString("digits"), result.senderDigits)
                    }
                    if (expected.has("network")) {
                        assertEquals("Network mismatch for $id", expected.getString("network"), result.network)
                    }
                    // Fields the notification does not give at all (a NayaPay credit has no TID).
                    val absent = expected.optJSONArray("absent")
                    for (a in 0 until (absent?.length() ?: 0)) {
                        val value = when (val key = absent!!.getString(a)) {
                            "tid" -> result.transactionId
                            "digits" -> result.senderDigits
                            "name" -> result.senderName
                            else -> error("unknown absent key $key in $id")
                        }
                        assertNull("$id: ${absent.getString(a)} must be absent", value)
                    }
                    // Text that must never end up in any captured field (e.g. the receiving account).
                    val banned = expected.optJSONArray("must_not_capture")
                    for (b in 0 until (banned?.length() ?: 0)) {
                        val text = banned!!.getString(b)
                        val captured = listOf(result.amountRaw, result.senderName, result.senderDigits, result.transactionId)
                        for (value in captured) {
                            assertFalse("$id: a captured field contains $text", value?.contains(text) == true)
                        }
                    }
                } else {
                    totalNegative++
                    assertNull("Fixture $id (${file.name}) should NOT match but returned: $result", result)
                }
            }
        }

        assertTrue("Must have tested positive fixtures", totalPositive >= 5)
        assertTrue("Must have tested negative fixtures", totalNegative >= 6)
    }

    private fun findProjectRoot(): File {
        var current: File? = File(System.getProperty("user.dir") ?: ".")
        while (current != null) {
            if (File(current, "pubspec.yaml").exists()) {
                return current
            }
            current = current.parentFile
        }
        return File("E:/PAIDCHECK")
    }
}
