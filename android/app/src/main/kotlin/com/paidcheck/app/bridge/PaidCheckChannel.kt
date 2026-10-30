package com.paidcheck.app.bridge

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import com.paidcheck.app.inbox.InboxStore
import com.paidcheck.app.DebugBridge
import com.paidcheck.app.listener.ListenerComponents
import com.paidcheck.app.listener.PaidCheckListenerService
import com.paidcheck.app.listener.SharedPrefsConsentStore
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

    fun configure(flutterEngine: FlutterEngine, context: Context) {
        val appContext = context.applicationContext
        inboxStore = ListenerComponents.inboxStore(appContext)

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
                                "connected" to PaidCheckListenerService.connected,
                                "last_connected_at" to prefs.getLong("last_connected_at", 0L),
                                "last_disconnected_at" to prefs.getLong("last_disconnected_at", 0L),
                                "last_payment_seen_at" to prefs.getLong("last_payment_seen_at", 0L)
                            )
                        )
                    }

                    "deviceKey" -> result.success(DeviceKey.of(appContext))

                    "requestRebind" -> {
                        // Only meaningful while access is on; the system ignores it otherwise.
                        result.success(
                            isListenerEnabled(appContext) &&
                                PaidCheckListenerService.requestRebind(appContext),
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
                        // The battery-optimisation list needs no permission. If a phone
                        // has no such screen, fall back to PaidCheck's App info page.
                        result.success(
                            startSettings(appContext, Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS) ||
                                openAppInfo(appContext),
                        )
                    }

                    "openAppInfo" -> result.success(openAppInfo(appContext))

                    "appVersion" -> result.success(appVersion(appContext))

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
                        val rules = ListenerComponents.loadRules(appContext)
                        for (pkg in rules.walletPackages) {
                            val network = rules.networkOf(pkg) ?: "unknown"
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

                    "setConsent" -> {
                        // Mirrors Dart's consent flag; the listener reads nothing until true (PRD 7.1).
                        SharedPrefsConsentStore(appContext).set(call.arguments as? Boolean ?: false)
                        result.success(null)
                    }

                    else -> {
                        // Simulator methods exist only in debug builds (DebugBridge).
                        if (!DebugBridge.handle(call, result, appContext)) result.notImplemented()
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

    /** "1.0.0 (1)": the version name and build number from the installed package. */
    @Suppress("DEPRECATION")
    private fun appVersion(context: Context): String = try {
        val info = context.packageManager.getPackageInfo(context.packageName, 0)
        val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) info.longVersionCode else info.versionCode.toLong()
        "${info.versionName ?: ""} ($code)".trim()
    } catch (_: Exception) {
        ""
    }

    /** PaidCheck's own App info page (where "Allow restricted settings" lives). */
    private fun openAppInfo(context: Context): Boolean = startSettings(
        context,
        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
        Uri.fromParts("package", context.packageName, null),
    )

    private fun startSettings(context: Context, action: String, data: Uri? = null): Boolean = try {
        val intent = Intent(action).apply {
            if (data != null) this.data = data
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        context.startActivity(intent)
        true
    } catch (_: Exception) {
        false
    }

    private fun isListenerEnabled(context: Context): Boolean {
        val flat = Settings.Secure.getString(context.contentResolver, "enabled_notification_listeners")
            ?: return false
        val myComponent = ComponentName(context, PaidCheckListenerService::class.java).flattenToString()
        return flat.split(":").any { it.equals(myComponent, ignoreCase = true) }
    }
}
