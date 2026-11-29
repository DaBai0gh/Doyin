package com.douying.app

import android.webkit.CookieManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "douying/device"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // 返回 "a=1; b=2" 形式的 cookie 头
                    "cookie" -> {
                        val url = call.argument<String>("url") ?: "https://www.douyin.com"
                        val cookie = try {
                            CookieManager.getInstance().getCookie(url)
                        } catch (e: Exception) {
                            null
                        }
                        result.success(cookie ?: "")
                    }
                    "flush" -> {
                        CookieManager.getInstance().flush()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
