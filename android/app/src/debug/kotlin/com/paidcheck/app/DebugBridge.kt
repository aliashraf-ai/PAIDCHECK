package com.paidcheck.app

import android.content.Context
import com.paidcheck.app.listener.ListenerComponents
import com.paidcheck.app.listener.NotificationText
import com.paidcheck.app.listener.PostedNotification
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Debug-only channel methods for the notification simulator (PRD 16.3).
 * The release and profile source sets have a stub that handles nothing, so
 * none of this reaches a release build.
 */
object DebugBridge {
    /** @return true if the call was handled here. */
    fun handle(call: MethodCall, result: MethodChannel.Result, context: Context): Boolean =
        when (call.method) {
            "simulateNotification" -> {
                simulate(call, result, context)
                true
            }
            "postNotification" -> {
                val title = call.argument<String>("title") ?: "PaidCheck"
                val text = call.argument<String>("text") ?: ""
                result.success(DebugSimulator.postNotification(context, title, text))
                true
            }
            else -> false
        }

    /**
     * Runs a fake notification through the *real* pipeline: consent, package
     * policy, parser, inbox. It reports only whether a payment was recorded,
     * never the parsed fields.
     */
    private fun simulate(call: MethodCall, result: MethodChannel.Result, context: Context) {
        val pkg = call.argument<String>("package") ?: ""
        val title = call.argument<String>("title")
        val text = call.argument<String>("text") ?: ""
        val timestamp = call.argument<Number>("timestamp")?.toLong() ?: System.currentTimeMillis()

        val recorded = ListenerComponents.pipeline(context).process(
            PostedNotification(pkg, timestamp) { NotificationText(title, text, null, null) },
        )
        result.success(
            mapOf(
                "matched" to recorded,
                "reason" to if (recorded) "Recorded" else
                    "Not recorded: no consent, package not enabled/allowed, or no credit rule matched",
            ),
        )
    }
}
