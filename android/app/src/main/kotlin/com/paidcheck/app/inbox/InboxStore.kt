package com.paidcheck.app.inbox

import android.content.ContentValues
import android.content.Context
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper
import com.paidcheck.app.listener.InboxSink
import com.paidcheck.app.listener.ParsedNotification

/**
 * Native inbox database (pc_inbox.db).
 * Kotlin-owned, single writer (§5).
 *
 * Privacy (§12.1): Contains ONLY parsed fields from notifications, never raw text.
 */
class InboxStore(context: Context) : SQLiteOpenHelper(context, DATABASE_NAME, null, DATABASE_VERSION), InboxSink {
    companion object {
        const val DATABASE_NAME = "pc_inbox.db"
        const val DATABASE_VERSION = 1
        const val TABLE_NAME = "inbox"
    }

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE $TABLE_NAME (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                source_package TEXT NOT NULL,
                network TEXT NOT NULL,
                amount_raw TEXT NOT NULL,
                transaction_id TEXT,
                sender_name TEXT,
                sender_digits TEXT,
                received_at INTEGER NOT NULL,
                rule_id TEXT NOT NULL,
                inserted_at INTEGER NOT NULL DEFAULT (strftime('%s','now') * 1000)
            )
            """.trimIndent()
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        // Schema migrations for pc_inbox.db
    }

    /** Stores exactly the parsed fields: no raw text, no balance, nothing else (PRD 12.1). */
    override fun insert(payment: ParsedNotification): Long = insert(
        sourcePackage = payment.sourcePackage,
        network = payment.network,
        amountRaw = payment.amountRaw,
        transactionId = payment.transactionId,
        senderName = payment.senderName,
        senderDigits = payment.senderDigits,
        receivedAt = payment.receivedAt,
        ruleId = payment.ruleId,
    )

    fun insert(
        sourcePackage: String,
        network: String,
        amountRaw: String,
        transactionId: String?,
        senderName: String?,
        senderDigits: String?,
        receivedAt: Long,
        ruleId: String
    ): Long {
        val db = writableDatabase
        val values = ContentValues().apply {
            put("source_package", sourcePackage)
            put("network", network)
            put("amount_raw", amountRaw)
            put("transaction_id", transactionId)
            put("sender_name", senderName)
            put("sender_digits", senderDigits)
            put("received_at", receivedAt)
            put("rule_id", ruleId)
        }
        return db.insert(TABLE_NAME, null, values)
    }

    fun drainAll(): List<Map<String, Any?>> {
        val db = readableDatabase
        val cursor: Cursor = db.query(TABLE_NAME, null, null, null, null, null, "id ASC")
        val results = mutableListOf<Map<String, Any?>>()
        cursor.use {
            while (it.moveToNext()) {
                val row = mutableMapOf<String, Any?>()
                row["id"] = it.getLong(it.getColumnIndexOrThrow("id"))
                row["source_package"] = it.getString(it.getColumnIndexOrThrow("source_package"))
                row["network"] = it.getString(it.getColumnIndexOrThrow("network"))
                row["amount_raw"] = it.getString(it.getColumnIndexOrThrow("amount_raw"))
                row["transaction_id"] = it.getStringOrNull("transaction_id")
                row["sender_name"] = it.getStringOrNull("sender_name")
                row["sender_digits"] = it.getStringOrNull("sender_digits")
                row["received_at"] = it.getLong(it.getColumnIndexOrThrow("received_at"))
                row["rule_id"] = it.getString(it.getColumnIndexOrThrow("rule_id"))
                results.add(row)
            }
        }
        return results
    }

    fun ackRows(ids: List<Long>) {
        if (ids.isEmpty()) return
        val db = writableDatabase
        val placeholders = ids.joinToString(",") { "?" }
        db.delete(TABLE_NAME, "id IN ($placeholders)", ids.map { it.toString() }.toTypedArray())
    }

    private fun Cursor.getStringOrNull(columnName: String): String? {
        val idx = getColumnIndexOrThrow(columnName)
        return if (isNull(idx)) null else getString(idx)
    }
}
