# Flutter & R8 ProGuard Rules for Production Release Builds
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# Keep Crashlytics line numbers and source file info for stack trace symbolication
-keepattributes SourceFile,LineNumberTable
-keep public class * extends java.lang.Exception

# Keep flutter_secure_storage / AndroidX Security Crypto classes
-keep class com.google.crypto.tink.** { *; }
-dontwarn com.google.crypto.tink.**
