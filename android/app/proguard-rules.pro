# v1.3.1 keep rules for the release build (R8 code shrinking + resource
# shrinking, which Flutter enables for release builds; stated explicitly in
# build.gradle.kts). The Flutter Gradle plugin adds this file automatically.

# flutter_local_notifications saves scheduled notifications with Gson and
# reads them back after a reboot or an app update (boot receiver). Keep its
# model classes and Gson's generic type information so that restore never
# fails after shrinking.
-keep class com.dexterous.flutterlocalnotifications.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keepattributes EnclosingMethod,InnerClasses
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class com.google.gson.reflect.TypeToken
-keep,allowobfuscation,allowshrinking class * extends com.google.gson.reflect.TypeToken
-dontwarn com.google.errorprone.annotations.**

# Plugins reached through Flutter method channels (registered by
# GeneratedPluginRegistrant; listed so a future shrinker change cannot
# drop them): sqflite, geolocator, sensors_plus, shared_preferences,
# share_plus.
-keep class com.tekartik.sqflite.** { *; }
-keep class com.baseflow.geolocator.** { *; }
-keep class dev.fluttercommunity.plus.sensors.** { *; }
-keep class dev.fluttercommunity.plus.share.** { *; }

# Flutter's deferred components (Play Core) are not used.
-dontwarn com.google.android.play.core.**
