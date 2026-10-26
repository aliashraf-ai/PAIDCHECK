package com.paidcheck.app.listener

import android.content.Context

/** Consent flag mirrored from Dart's `setConsent` (PRD 5.1). Off until the owner agrees. */
class SharedPrefsConsentStore(context: Context) : ConsentStore {
    private val prefs = context.applicationContext
        .getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    override fun isGiven(): Boolean = prefs.getBoolean(KEY, false)

    override fun set(given: Boolean) {
        prefs.edit().putBoolean(KEY, given).apply()
    }

    private companion object {
        const val PREFS = "paidcheck_consent"
        const val KEY = "consent_given"
    }
}
