package com.paidcheck.app.listener

import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.File

/**
 * Privacy enforcement unit test (§7.1, §12.1, §12.3).
 *
 * Fails the build if any Log.* calls appear in listener/ containing notification content.
 */
class NotificationPrivacyTest {

    @Test
    fun testNoNotificationContentLogged() {
        val root = findProjectRoot()
        val listenerDir = File(root, "android/app/src/main/kotlin/com/paidcheck/app/listener")
        assertTrue("Listener directory must exist", listenerDir.exists())

        val ktFiles = listenerDir.listFiles { _, name -> name.endsWith(".kt") } ?: emptyArray()
        assertTrue("Kotlin listener files must exist", ktFiles.isNotEmpty())

        val forbiddenLogPatterns = listOf(
            Regex("""Log\.[vidwe]\s*\(.*?(?:title|text|bigText|parsed|amount|sender|extras|sbn).*?\)""", RegexOption.IGNORE_CASE),
            Regex("""println\s*\(.*?(?:title|text|bigText|parsed|amount|sender|extras|sbn).*?\)""", RegexOption.IGNORE_CASE),
            Regex("""System\.out\.print.*?(?:title|text|bigText|parsed|amount|sender|extras|sbn)""", RegexOption.IGNORE_CASE)
        )

        for (file in ktFiles) {
            val content = file.readText()
            for (pattern in forbiddenLogPatterns) {
                val match = pattern.find(content)
                assertFalse(
                    "PRIVACY VIOLATION in ${file.name}: Log/print of notification content found: '${match?.value}'",
                    match != null
                )
            }
        }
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
