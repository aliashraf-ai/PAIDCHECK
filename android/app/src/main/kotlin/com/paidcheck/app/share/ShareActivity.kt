package com.paidcheck.app.share

import android.content.Intent
import android.os.Bundle
import com.paidcheck.app.bridge.PaidCheckChannel
import com.paidcheck.app.host.HostChannels
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Receives a screenshot shared from WhatsApp (PRD 8.1). Own task, never in
 * Recents, opens straight on the check flow, and `finish()` drops the person
 * back in the chat. The image bytes are read in [onCreate] / [onNewIntent]
 * because the sharing app's read grant is temporary.
 */
class ShareActivity : FlutterActivity() {
    private val host = HostChannels(this) { intent }

    override fun getInitialRoute(): String = "/share-check"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        host.captureShare(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        host.captureShare(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PaidCheckChannel.configure(flutterEngine, applicationContext)
        host.register(flutterEngine)
    }
}
