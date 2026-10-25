package com.paidcheck.app.listener

/**
 * Result of successfully parsing an incoming payment notification.
 *
 * Contains ONLY the parsed fields; never raw text (PRD 5, 12.1). `toString`
 * is redacted so a stray `"$parsed"` in a log line can't leak a payment.
 */
data class ParsedNotification(
    val sourcePackage: String,
    val network: String,
    val amountRaw: String,
    val transactionId: String?,
    val senderName: String?,
    val senderDigits: String?,
    val receivedAt: Long,
    val ruleId: String,
) {
    override fun toString(): String = "ParsedNotification(redacted, rule=$ruleId)"
}
