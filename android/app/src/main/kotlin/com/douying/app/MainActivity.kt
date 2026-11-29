package com.douying.app

import android.os.Handler
import android.os.Looper
import android.webkit.CookieManager
import android.webkit.WebView
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "douying/device"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // 必须显式开启，否则 WebView 里 JS 设的 cookie 读不到
        try {
            CookieManager.getInstance().setAcceptCookie(true)
        } catch (_: Exception) {
        }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "cookie" -> {
                        val url = call.argument<String>("url") ?: "https://www.douyin.com"
                        val cm = CookieManager.getInstance()
                        // 先在主线程 flush，再读，保证拿到最新值
                        Handler(Looper.getMainLooper()).post {
                            try {
                                cm.flush()
                                cm.setAcceptCookie(true)
                                val c = cm.getCookie(url) ?: ""
                                result.success(c)
                            } catch (e: Exception) {
                                result.error("cookie_error", e.message, null)
                            }
                        }
                    }
                    "flush" -> {
                        Handler(Looper.getMainLooper()).post {
                            try {
                                CookieManager.getInstance().flush()
                                result.success(true)
                            } catch (e: Exception) {
                                result.error("flush_error", e.message, null)
                            }
                        }
                    }
                    // 诊断：报告 WebView 是否可用、版本、cookie 开关
                    "webviewInfo" -> {
                        val info = mutableMapOf<String, Any?>()
                        try {
                            val pkg = WebView.getCurrentWebViewPackage()
                            info["webviewPackage"] = pkg?.packageName ?: "unknown"
                            info["webviewVersion"] = pkg?.versionName ?: "unknown"
                        } catch (e: Exception) {
                            info["webviewPackage"] = "error: ${e.message}"
                        }
                        info["acceptCookie"] = CookieManager.getInstance().acceptCookie()
                        result.success(info)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
