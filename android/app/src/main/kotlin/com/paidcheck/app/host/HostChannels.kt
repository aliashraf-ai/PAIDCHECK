package com.paidcheck.app.host

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.view.WindowManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * What the Flutter side asks of its host activity (PRD 5.1, 8.1):
 *  - `com.paidcheck/share`: `getSharedImage`, `pickImage`, `finish`
 *  - `com.paidcheck/window`: `setSecure(bool)` (FLAG_SECURE)
 *
 * Image bytes are read the moment they are handed over (a WhatsApp read grant
 * is temporary), returned once, and never written anywhere. No storage
 * permission is requested: the system picker and the share grant are enough.
 */
class HostChannels(
    private val activity: Activity,
    /** The intent that opened this activity, for the share task; null elsewhere. */
    private val sharedIntent: () -> Intent? = { null },
) {
    private var pending: MethodChannel.Result? = null
    private var shared: Map<String, Any?>? = null

    fun register(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, "com.paidcheck/share")
            .setMethodCallHandler(::onShare)
        MethodChannel(engine.dartExecutor.binaryMessenger, "com.paidcheck/window")
            .setMethodCallHandler { call, result ->
                if (call.method == "setSecure") {
                    val on = call.arguments as? Boolean ?: false
                    if (on) {
                        activity.window.setFlags(
                            WindowManager.LayoutParams.FLAG_SECURE,
                            WindowManager.LayoutParams.FLAG_SECURE,
                        )
                    } else {
                        activity.window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    /** Reads the shared image(s) from a new share intent. Call from onCreate/onNewIntent. */
    fun captureShare(intent: Intent?) {
        shared = intent?.let(::readShare)
    }

    private fun onShare(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getSharedImage" -> {
                val value = shared ?: sharedIntent()?.let(::readShare)
                shared = null // handed over once
                result.success(value ?: mapOf("error" to "unreadable"))
            }

            "pickImage" -> {
                if (pending != null) {
                    result.success(mapOf("error" to "cancelled"))
                    return
                }
                pending = result
                val pick = Intent(Intent.ACTION_GET_CONTENT).apply {
                    type = "image/*"
                    addCategory(Intent.CATEGORY_OPENABLE)
                }
                try {
                    @Suppress("DEPRECATION")
                    activity.startActivityForResult(pick, PICK_IMAGE)
                } catch (_: Exception) {
                    pending = null
                    result.success(mapOf("error" to "unreadable"))
                }
            }

            "finish" -> {
                result.success(null)
                activity.finish()
            }

            else -> result.notImplemented()
        }
    }

    /** Forward from the activity's onActivityResult. Returns true if handled. */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != PICK_IMAGE) return false
        val result = pending ?: return true
        pending = null
        val uri = data?.data
        result.success(
            if (resultCode != Activity.RESULT_OK || uri == null) mapOf("error" to "cancelled")
            else readOne(uri, 1),
        )
        return true
    }

    private fun readShare(intent: Intent): Map<String, Any?> {
        val uris = when (intent.action) {
            Intent.ACTION_SEND -> listOfNotNull(streamOf(intent))
            Intent.ACTION_SEND_MULTIPLE -> streamsOf(intent)
            else -> emptyList()
        }
        val first = uris.firstOrNull() ?: return mapOf("error" to "not_image")
        return readOne(first, uris.size)
    }

    private fun readOne(uri: Uri, count: Int): Map<String, Any?> {
        val type = activity.contentResolver.getType(uri)
        if (type != null && !type.startsWith("image/")) return mapOf("error" to "not_image")
        return try {
            val bytes = activity.contentResolver.openInputStream(uri)?.use { it.readBytes() }
                ?: return mapOf("error" to "unreadable")
            if (bytes.size > MAX_BYTES) mapOf("error" to "too_large")
            else mapOf("bytes" to bytes, "mime" to type, "count" to count)
        } catch (_: Exception) {
            mapOf("error" to "unreadable")
        }
    }

    @Suppress("DEPRECATION")
    private fun streamOf(intent: Intent): Uri? = intent.getParcelableExtra(Intent.EXTRA_STREAM)

    @Suppress("DEPRECATION")
    private fun streamsOf(intent: Intent): List<Uri> =
        intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM) ?: emptyList()

    companion object {
        private const val PICK_IMAGE = 7101
        private const val MAX_BYTES = 20 * 1024 * 1024
    }
}
