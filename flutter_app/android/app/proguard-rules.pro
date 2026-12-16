# Flutter release shrink. Dart obfuscation is a build flag (--obfuscate),
# separate from R8. Keep the embedding and the app entry so plugins still start.
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class com.snapfast.app.** { *; }
-dontwarn io.flutter.embedding.**
