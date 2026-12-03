# Release shrinking rules (R8).

# flutter_local_notifications stores scheduled reminders with Gson; keep the
# plugin classes and the generic type information Gson needs.
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken

# Flutter's engine refers to Play Core (deferred components) which this app
# does not use.
-dontwarn com.google.android.play.core.**
