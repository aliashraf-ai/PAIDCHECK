package com.paidcheck.app.bridge

import android.content.Context
import android.provider.Settings
import java.security.MessageDigest

/**
 * The phone's key for server-side free checks (PRD 13.3):
 * `hex(sha256("paidcheck-device-v1:" + ANDROID_ID))`. ANDROID_ID survives
 * reinstalls and changes only on a factory reset. Only this hash leaves the
 * phone, and the server stores only an HMAC of it.
 */
object DeviceKey {
    private const val PREFIX = "paidcheck-device-v1:"

    fun hash(androidId: String): String =
        MessageDigest.getInstance("SHA-256")
            .digest((PREFIX + androidId).toByteArray(Charsets.UTF_8))
            .joinToString("") { "%02x".format(it) }

    /** Null if Android gives no ID (the caller then treats the phone as unverifiable). */
    fun of(context: Context): String? {
        val id = Settings.Secure.getString(context.contentResolver, Settings.Secure.ANDROID_ID)
        return if (id.isNullOrEmpty()) null else hash(id)
    }
}
