package com.paidcheck.app

import android.content.Context

/**
 * Release stub. No notification simulation allowed in release builds (§16 M2.6, Acceptance e).
 */
object DebugSimulator {
    fun postNotification(context: Context, title: String, text: String): Boolean {
        return false
    }
}
