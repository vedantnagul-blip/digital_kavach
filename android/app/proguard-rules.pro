# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Firebase
-keep class com.google.firebase.** { *; }
-dontwarn com.google.firebase.**

# ML Kit
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# WorkManager
-keep class androidx.work.** { *; }

# NotificationListenerService
-keep class android.service.notification.** { *; }

# Keep line numbers for Crashlytics
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception
-keepattributes *Annotation*

# Digital Kavach embedded Python bridge (reflection-safe)
-keep class com.digitalkavach.app.PythonBridge { *; }
-keep class com.digitalkavach.app.PythonResourceInstaller { *; }
-keep class com.chaquo.python.** { *; }
-dontwarn com.chaquo.python.**