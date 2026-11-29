# Flutter 引擎
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-dontwarn io.flutter.**

# video_player / webview / image_picker / shared_preferences 插件
-keep class com.fluttercandies.** { *; }
-keep class io.flutter.plugins.webviewflutter.** { *; }
-keep class io.flutter.plugins.videoplayer.** { *; }
-keep class io.flutter.plugins.imagepicker.** { *; }
-keep class io.flutter.plugins.sharedpreferences.** { *; }

# AndroidX WebKit（webview_flutter 依赖）
-keep class androidx.webkit.** { *; }
-dontwarn androidx.webkit.**

# 保留注解与泛型信息
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod

# 去掉日志
-assumenosideeffects class android.util.Log {
    public static *** d(...);
    public static *** v(...);
    public static *** i(...);
}
