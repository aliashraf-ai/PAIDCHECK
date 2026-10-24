package com.paidcheck.app.bridge

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import android.provider.Settings
import com.paidcheck.app.inbox.InboxStore
import com.paidcheck.app.listener.NotificationParser
import com.paidcheck.app.listener.PaidCheckListenerService
import com.paidcheck.app.listener.ParserRules
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

/**
 * Bridge between Flutter and native Android layer (§5).
 * MethodChannel for requests/responses; EventChannel for inboxUpdated events.
 */
object PaidCheckChannel {
    private const val METHOD_CHANNEL = "com.paidcheck/bridge"
    private const val EVENT_CHANNEL = "com.paidcheck/inbox_events"

    private var eventSink: EventChannel.EventSink? = null
    private var inboxStore: InboxStore? = null
    private var parser: NotificationParser? = null

    fun configure(flutterEngine: FlutterEngine, context: Context) {
        val appContext = context.applicationContext
        inboxStore = InboxStore(appContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "ping" -> {
                        result.success("pong")
                    }

                    "drainInbox" -> {
                        val rows = inboxStore?.drainAll() ?: emptyList<Map<String, Any?>>()
                        result.success(rows)
                    }

                    "ackInbox" -> {
                        val ids = (call.arguments as? List<*>)
                            ?.filterIsInstance<Number>()
                            ?.map { it.toLong() }
                            ?: emptyList()
                        inboxStore?.ackRows(ids)
                        result.success(null)
                    }

                    "listenerStatus" -> {
                        val isEnabled = isListenerEnabled(appContext)
                        val prefs = appContext.getSharedPreferences("paidcheck_listener", Context.MODE_PRIVATE)
                        result.success(
                            mapOf(
                                "enabled" to isEnabled,
                                "last_connected_at" to prefs.getLong("last_connected_at", 0L),
                                "last_disconnected_at" to prefs.getLong("last_disconnected_at", 0L),
                                "last_payment_seen_at" to prefs.getLong("last_payment_seen_at", 0L)
                            )
                        )
                    }

                    "openListenerSettings" -> {
                        try {
                            val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            appContext.startActivity(intent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("SETTINGS_ERROR", e.message, null)
                        }
                    }

                    "openBatterySettings" -> {
                        // Stub per M2 requirements (§16 M2.4)
                        result.success(true)
                    }

                    "isBatteryOptimised" -> {
                        try {
                            val pm = appContext.getSystemService(Context.POWER_SERVICE) as PowerManager
                            val isIgnoring = pm.isIgnoringBatteryOptimizations(appContext.packageName)
                            result.success(!isIgnoring) // true if battery optimised
                        } catch (_: Exception) {
                            result.success(true)
                        }
                    }

                    "installedPackages" -> {
                        val pm = appContext.packageManager
                        val installedList = mutableListOf<Map<String, String>>()
                        for ((pkg, network) in ParserRules.ALLOWLIST_PACKAGES) {
                            try {
                                val info = pm.getApplicationInfo(pkg, 0)
                                val label = pm.getApplicationLabel(info).toString()
                                installedList.add(
                                    mapOf(
                                        "package" to pkg,
                                        "network" to network,
                                        "name" to label
                                    )
                                )
                            } catch (_: Exception) {
                                // App is not installed on this device
                            }
                        }
                        result.success(installedList)
                    }

                    "setEnabledPackages" -> {
                        val packages = (call.arguments as? List<*>)
                            ?.filterIsInstance<String>()
                            ?.toSet()
                            ?: emptySet()
                        appContext.getSharedPreferences("paidcheck_packages", Context.MODE_PRIVATE)
                            .edit()
                            .putStringSet("enabled_packages", packages)
                            .apply()
                        result.success(true)
                    }

                    "simulateNotification" -> {
                        // Debug simulation companion (§15.3, §16 M2)
                        val pkg = call.argument<String>("package") ?: ""
                        val title = call.argument<String>("title")
                        val text = call.argument<String>("text") ?: ""
                        val timestamp = (call.argument<Number>("timestamp")?.toLong())
                            ?: System.currentTimeMillis()

                        // Check deny list
                        if (ParserRules.isDenied(appContext, pkg)) {
                            result.success(
                                mapOf(
                                    "matched" to false,
                                    "reason" to "Package is denied (messaging/SMS app)"
                                )
                            )
                            return@setMethodCallHandler
                        }

                        // Lazy load parser
                        val p = parser ?: try {
                            NotificationParser(appContext).also { parser = it }
                        } catch (e: Exception) {
                            result.error("PARSER_INIT_ERROR", e.message, null)
                            return@setMethodCallHandler
                        }

                        val parsed = p.parse(
                            packageName = pkg,
                            title = title,
                            text = text,
                            postTime = timestamp
                        )

                        if (parsed != null) {
                            // Insert into pc_inbox.db
                            val rowId = inboxStore?.insert(
                                sourcePackage = parsed.sourcePackage,
                                network = parsed.network,
                                amountRaw = parsed.amountRaw,
                                transactionId = parsed.transactionId,
                                senderName = parsed.senderName,
                                senderDigits = parsed.senderDigits,
                                receivedAt = parsed.receivedAt,
                                ruleId = parsed.ruleId
                            ) ?: -1L

                            val now = System.currentTimeMillis()
                            appContext.getSharedPreferences("paidcheck_listener", Context.MODE_PRIVATE)
                                .edit()
                                .putLong("last_payment_seen_at", now)
                                .apply()

                            notifyInboxUpdated()

                            result.success(
                                mapOf(
                                    "matched" to true,
                                    "inbox_id" to rowId,
                                    "network" to parsed.network,
                                    "amount_raw" to parsed.amountRaw,
                                    "transaction_id" to parsed.transactionId,
                                    "sender_name" to parsed.senderName,
                                    "sender_digits" to parsed.senderDigits,
                                    "rule_id" to parsed.ruleId,
                                    "received_at" to parsed.receivedAt
                                )
                            )
                        } else {
                            result.success(
                                mapOf(
                                    "matched" to false,
                                    "reason" to "Notification text did not match any credit rule"
                                )
                            )
                        }
                    }

                    "postNotification" -> {
                        val title = call.argument<String>("title") ?: "PaidCheck"
                        val text = call.argument<String>("text") ?: ""
                        val posted = com.paidcheck.app.DebugSimulator.postNotification(appContext, title, text)
                        result.success(posted)
                    }

                    else -> {
                        result.notImplemented()
                    }
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                }

                override fun onCancel(arguments: Any?) {
                    eventSink = null
                }
            })
    }

    fun notifyInboxUpdated() {
        eventSink?.success("inbox_updated")
    }

    private fun isListenerEnabled(context: Context): Boolean {
        val flat = Settings.Secure.getString(context.contentResolver, "enabled_notification_listeners")
            ?: return false
        val myComponent = ComponentName(context, PaidCheckListenerService::class.java).flattenToString()
        return flat.split(":").any { it.equals(myComponent, ignoreCase = true) }
    }
}
