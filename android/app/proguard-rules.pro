# Flutter wrapper / embedding
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.embedding.** { *; }
-dontwarn io.flutter.embedding.**

# PAAPP native Android entry points (alarm & daily backup receivers/services/activity)
-keep class com.sdco.app.paapp.MainActivity { *; }
-keep class com.sdco.app.paapp.alarm.** { *; }
-keep class com.sdco.app.paapp.backup.** { *; }

# flutter_local_notifications (uses Gson reflection for scheduled notification payloads)
-keepattributes Signature, *Annotation*, InnerClasses, EnclosingMethod
-keep class com.dexterous.** { *; }
-keep class com.google.gson.reflect.TypeToken { *; }
-keep class * extends com.google.gson.reflect.TypeToken
-keepclassmembers,allowobfuscation class * {
    @com.google.gson.annotations.SerializedName <fields>;
}

# Remove verbose debug logs in release builds
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
}
