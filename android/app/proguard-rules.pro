# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep AndroidX Biometric / local_auth classes
-keep class androidx.biometric.** { *; }
-keep class io.flutter.plugins.localauth.** { *; }

# Keep Firebase / Google Play Services annotations
-dontwarn com.google.errorprone.annotations.**
-dontwarn javax.annotation.**

# Flutter Play Store deferred components (optional, not bundled)
-dontwarn com.google.android.play.core.**
