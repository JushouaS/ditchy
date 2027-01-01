# Ditchy Android R8 / ProGuard release rules

# Keep Ditchy's optional non-Latin ML Kit compileOnly references quiet during R8 shrinking
# (Ditchy intentionally ships Latin-only on-device OCR for minimal APK size and zero network downloads)
-dontwarn com.google.mlkit.vision.text.chinese.**
-dontwarn com.google.mlkit.vision.text.devanagari.**
-dontwarn com.google.mlkit.vision.text.japanese.**
-dontwarn com.google.mlkit.vision.text.korean.**

# Keep ML Kit native/reflection entry points
-keep class com.google.mlkit.** { *; }
-keep class com.google.android.gms.internal.mlkit_vision_text_common.** { *; }

# Keep flutter_local_notifications receivers and payload models
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Keep WorkManager dispatchers & workers
-keep class dev.fluttercommunity.workmanager.** { *; }
-keep class androidx.work.** { *; }

# Keep SQLite3 / Drift JNI bindings
-keep class org.sqlite.** { *; }
