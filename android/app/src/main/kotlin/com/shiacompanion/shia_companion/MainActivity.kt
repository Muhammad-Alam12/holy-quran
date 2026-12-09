package com.shiacompanion.shia_companion

import android.content.ActivityNotFoundException
import android.content.Intent
import android.hardware.GeomagneticField
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var preview: MediaPlayer? = null
    private var soundChannel: MethodChannel? = null

    private fun stopPreview() {
        preview?.let {
            try {
                it.stop()
            } catch (_: IllegalStateException) {
            }
            it.release()
        }
        preview = null
    }

    override fun onDestroy() {
        stopPreview()
        super.onDestroy()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // v1.3.1: in-app preview of the bundled adhan straight from res/raw
        // (the same files the notification channels play), so the APK no
        // longer carries a second copy under Flutter assets.
        soundChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "shia_companion/sound")
        soundChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "play" -> {
                    stopPreview()
                    val name = call.argument<String>("raw") ?: ""
                    val id = resources.getIdentifier(name, "raw", packageName)
                    if (id == 0) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    try {
                        val attrs = AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_MEDIA)
                            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                            .build()
                        val player = MediaPlayer.create(this, id, attrs, 0)
                        if (player == null) {
                            result.success(false)
                            return@setMethodCallHandler
                        }
                        player.setOnCompletionListener {
                            if (preview === it) stopPreview()
                            soundChannel?.invokeMethod("complete", name)
                        }
                        preview = player
                        player.start()
                        result.success(true)
                    } catch (e: Exception) {
                        stopPreview()
                        result.success(false)
                    }
                }
                "stop" -> {
                    stopPreview()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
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
                    val body = call.argument<String>("body")
                    val intent = Intent(Intent.ACTION_SENDTO).apply {
                        data = Uri.parse("mailto:")
                        putExtra(Intent.EXTRA_EMAIL, arrayOf(to))
                        putExtra(Intent.EXTRA_SUBJECT, subject)
                        if (body != null) putExtra(Intent.EXTRA_TEXT, body)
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
