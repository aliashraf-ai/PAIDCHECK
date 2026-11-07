package com.paidcheck.app.listener

import android.content.Context
import org.json.JSONObject

/**
 * Validates rule files shape on Kotlin startup (§16 M1 item 6).
 */
object RulesLoader {
    data class ValidationResult(val success: Boolean, val message: String)

    fun validate(context: Context): ValidationResult {
        return try {
            val assetManager = context.assets

            // 1. notification_rules.json
            val notifStream = assetManager.open("flutter_assets/assets/rules/notification_rules.json")
            val notifContent = notifStream.bufferedReader().use { it.readText() }
            val notifJson = JSONObject(notifContent)
            if (!notifJson.has("version") || !notifJson.has("packages")) {
                return ValidationResult(false, "notification_rules.json invalid shape")
            }

            // 2. receipt_rules.json
            val receiptStream = assetManager.open("flutter_assets/assets/rules/receipt_rules.json")
            val receiptContent = receiptStream.bufferedReader().use { it.readText() }
            val receiptJson = JSONObject(receiptContent)
            if (!receiptJson.has("version") || !receiptJson.has("networks")) {
                return ValidationResult(false, "receipt_rules.json invalid shape")
            }

            // 3. generic_rules.json: the vocabulary of the generic fallback extractor
            val genericStream = assetManager.open("flutter_assets/assets/rules/generic_rules.json")
            val genericJson = JSONObject(genericStream.bufferedReader().use { it.readText() })
            if (!genericJson.has("version") || !genericJson.has("incoming_words")) {
                return ValidationResult(false, "generic_rules.json invalid shape")
            }

            ValidationResult(true, "All rules validated successfully")
        } catch (e: Exception) {
            ValidationResult(false, "Rules validation error: ${e.message}")
        }
    }
}
