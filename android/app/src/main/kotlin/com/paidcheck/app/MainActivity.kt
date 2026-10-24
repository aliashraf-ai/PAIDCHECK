package com.paidcheck.app

import android.os.Bundle
import com.paidcheck.app.bridge.PaidCheckChannel
import com.paidcheck.app.listener.RulesLoader
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PaidCheckChannel.configure(flutterEngine, applicationContext)
        // Validate rules shape on startup (§16 M1 item 6)
        RulesLoader.validate(applicationContext)
    }
}
