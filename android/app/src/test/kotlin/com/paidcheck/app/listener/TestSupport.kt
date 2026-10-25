package com.paidcheck.app.listener

import java.io.File

/** Shared fakes and fixtures for listener tests. No Android types. */
object TestSupport {
    const val WALLET = "com.techlogix.mobilinkcustomer"
    const val OTHER_WALLET = "com.easypaisa.easypaisa"

    /** A credit notification that also contains a balance, which must never be captured. */
    const val CREDIT_WITH_BALANCE =
        "You have received Rs 2,500 from Ayesha Khan (0300****567). TID 8T4K2M9QXL. Avl Bal Rs 98,765.43"

    /** Rule file where JazzCash is VERIFIED and Easypaisa is still PLACEHOLDER. */
    val RULES_JSON = """
        {
          "version": 1,
          "packages": {
            "$WALLET": {
              "network": "jazzcash",
              "rules": [{
                "id": "jc_v1", "status": "VERIFIED",
                "must_contain_any": ["received"],
                "must_not_contain_any": ["sent", "OTP"],
                "pattern": "(?i)received\\s+Rs\\.?\\s*(?<amount>[\\d,]+(?:\\.\\d{1,2})?)\\s+from\\s+(?<name>[^().]+?)(?:\\s*\\((?<digits>[\\d*]+)\\))?\\s*\\..*?(?:TID|Trx ID)[:\\s]*(?<tid>[A-Z0-9]+)"
              }]
            },
            "$OTHER_WALLET": {
              "network": "easypaisa",
              "rules": [{
                "id": "ep_v1", "status": "PLACEHOLDER",
                "must_contain_any": ["received"],
                "must_not_contain_any": ["sent"],
                "pattern": "(?i)received\\s+Rs\\.?\\s*(?<amount>[\\d,]+)"
              }]
            }
          }
        }
    """.trimIndent()

    fun rules(json: String = RULES_JSON, inject: (org.json.JSONObject) -> Unit = {}) =
        NotificationRules.parse(json, inject)

    fun projectRoot(): File {
        var current: File? = File(System.getProperty("user.dir") ?: ".")
        while (current != null) {
            if (File(current, "pubspec.yaml").exists()) return current
            current = current.parentFile
        }
        error("pubspec.yaml not found above ${System.getProperty("user.dir")}")
    }

    class FakeConsent(var given: Boolean = false) : ConsentStore {
        override fun isGiven() = given
        override fun set(given: Boolean) {
            this.given = given
        }
    }

    class FakeInbox : InboxSink {
        val stored = mutableListOf<ParsedNotification>()
        override fun insert(payment: ParsedNotification): Long {
            stored += payment
            return stored.size.toLong()
        }
    }

    class FakeMisses : ParseErrorSink {
        val misses = mutableListOf<Triple<String, Int, String>>()
        override fun onParseMiss(packageName: String, length: Int, mask: String) {
            misses += Triple(packageName, length, mask)
        }
    }

    /** A notification whose text reader records whether it was ever called. */
    class Probe(pkg: String, text: String, title: String? = null, postTime: Long = 1000L) {
        var readCalls = 0
            private set
        val notification = PostedNotification(pkg, postTime) {
            readCalls++
            NotificationText(title, text, null, null)
        }
    }
}
