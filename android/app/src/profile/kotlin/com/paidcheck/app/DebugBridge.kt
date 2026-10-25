package com.paidcheck.app

import android.content.Context
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Release stub. The notification simulator exists only in debug builds
 * (PRD 16.3), so there is nothing to handle here.
 */
object DebugBridge {
    @Suppress("UNUSED_PARAMETER")
    fun handle(call: MethodCall, result: MethodChannel.Result, context: Context): Boolean = false
}