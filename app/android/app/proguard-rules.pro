# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# Keep Freezed/JSON serialization classes
-keepclassmembers class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Preserve generic type information for Gson
-keepattributes Signature
-keepattributes *Annotation*

# Flutter's embedding references Play Core for deferred components, which this
# app does not use (and so does not bundle). The `-keep class io.flutter.**`
# rule above keeps those references alive, so R8 fails on the missing classes
# unless told they are intentionally absent.
-dontwarn com.google.android.play.core.**
