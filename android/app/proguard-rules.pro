# Preserve SharedPreferences Pigeon bindings and Kotlin coroutines
-keep class io.flutter.plugins.sharedpreferences.** { *; }
-keep interface io.flutter.plugins.sharedpreferences.** { *; }
-dontwarn io.flutter.plugins.sharedpreferences.**

-keep class kotlin.coroutines.** { *; }
-keep interface kotlin.coroutines.** { *; }

-keep class kotlin.Result** { *; }