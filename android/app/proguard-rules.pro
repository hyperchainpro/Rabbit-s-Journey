# Flutter and its plugins ship their own consumer ProGuard rules, so this file
# only needs project-specific additions. Keep the embedding and plugin classes
# untouched to avoid stripped reflection targets.
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.embedding.**
