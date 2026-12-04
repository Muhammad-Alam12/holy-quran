package com.shiacompanion.shia_companion

import android.hardware.GeomagneticField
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
    }
}
