package com.douying.app

import android.app.DownloadManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Environment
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
                    "shareText" -> {
                        try {
                            val text = call.argument<String>("text") ?: ""
                            val intent = Intent(Intent.ACTION_SEND).apply {
                                type = "text/plain"
                                putExtra(Intent.EXTRA_TEXT, text)
                            }
                            startActivity(Intent.createChooser(intent, "分享作品"))
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("share_error", e.message, null)
                        }
                    }
                    "openUrl" -> {
                        try {
                            val url = call.argument<String>("url") ?: ""
                            val uri = Uri.parse(url)
                            require(uri.scheme == "https" || uri.scheme == "http")
                            startActivity(Intent(Intent.ACTION_VIEW, uri))
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("open_error", e.message, null)
                        }
                    }
                    "downloadVideo" -> {
                        try {
                            val uri = Uri.parse(call.argument<String>("url") ?: "")
                            require(uri.scheme == "https")
                            val id = (call.argument<String>("id") ?: "video")
                                .replace(Regex("[^a-zA-Z0-9_-]"), "")
                            val request = DownloadManager.Request(uri).apply {
                                setTitle("Traces · $id")
                                setMimeType("video/mp4")
                                addRequestHeader("Referer", "https://www.douyin.com/")
                                addRequestHeader("User-Agent", call.argument<String>("ua") ?: "")
                                val cookie = CookieManager.getInstance().getCookie("https://www.douyin.com")
                                if (!cookie.isNullOrBlank()) addRequestHeader("Cookie", cookie)
                                setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                                setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, "Traces/${id}_${System.currentTimeMillis()}.mp4")
                            }
                            val manager = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
                            result.success(manager.enqueue(request))
                        } catch (e: Exception) {
                            result.error("download_error", e.message, null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
