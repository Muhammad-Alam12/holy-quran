package com.shiacompanion.shia_companion

import android.content.ActivityNotFoundException
import android.content.Intent
import android.hardware.GeomagneticField
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Magnetic declination for the qibla compass (magnetic -> true north).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shia_companion/geomag")
            .setMethodCallHandler { call, result ->
                if (call.method == "declination") {
                    try {
                        val lat = (call.argument<Number>("lat") ?: 0.0).toFloat()
                        val lng = (call.argument<Number>("lng") ?: 0.0).toFloat()
                        val field = GeomagneticField(lat, lng, 0f, System.currentTimeMillis())
                        result.success(field.declination.toDouble())
                    } catch (e: Exception) {
                        result.error("geomag", e.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
        // Contact Us: open the user's e-mail app (no extra package needed).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shia_companion/intents")
            .setMethodCallHandler { call, result ->
                if (call.method == "email") {
                    val to = call.argument<String>("to") ?: ""
                    val subject = call.argument<String>("subject") ?: ""
                    val intent = Intent(Intent.ACTION_SENDTO).apply {
                        data = Uri.parse("mailto:")
                        putExtra(Intent.EXTRA_EMAIL, arrayOf(to))
                        putExtra(Intent.EXTRA_SUBJECT, subject)
                    }
                    try {
                        startActivity(intent)
                        result.success(true)
                    } catch (e: ActivityNotFoundException) {
                        result.success(false)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
