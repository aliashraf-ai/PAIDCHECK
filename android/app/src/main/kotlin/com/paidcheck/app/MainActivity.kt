package com.paidcheck.app

import android.content.Intent
import com.paidcheck.app.bridge.PaidCheckChannel
import com.paidcheck.app.host.HostChannels
import com.paidcheck.app.listener.RulesLoader
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    private val host = HostChannels(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PaidCheckChannel.configure(flutterEngine, applicationContext)
        host.register(flutterEngine)
        // Validate rules shape on startup (§16 M1 item 6)
        RulesLoader.validate(applicationContext)
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!host.onActivityResult(requestCode, resultCode, data)) {
            @Suppress("DEPRECATION")
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
