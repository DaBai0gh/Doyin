import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

import 'device_bridge.dart';

/// App 内的「桥」：一个隐藏 WebView 停在 douyin.com 上跑 JS，
/// 抖音的脚本会生成 ttwid / __ac_signature 这些必需 cookie。
/// 拿到 cookie 后所有请求都用 Dart 发（不走页面 fetch，稳）。
class CookieProvider {
  CookieProvider._();
  static final CookieProvider instance = CookieProvider._();

  WebViewController? _vc;
  final Completer<void> _ready = Completer<void>();
  String _cookie = '';
  bool _booting = false;
  String? _error;

  bool get isReady => _ready.isCompleted && _cookie.isNotEmpty;
  String get cookie => _cookie;
  String? get error => _error;

  // 桌面 UA：抖音 Web 端对桌面指纹放行，手机 WebView 指纹会被打回风控页
  static const ua =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

  void attach(WebViewController vc) {
    _vc = vc;
  }

  Future<void> bootstrap() async {
    if (_booting || _ready.isCompleted) return;
    final vc = _vc;
    if (vc == null) return;
    _booting = true;
    try {
      await vc.setJavaScriptMode(JavaScriptMode.unrestricted);
      await vc.loadRequest(Uri.parse('https://www.douyin.com/'));
      // 轮询直到 ttwid 出现（抖音 JS 生成，通常 2-5 秒）
      for (var i = 0; i < 30; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        await DeviceBridge.flush();
        final c = await DeviceBridge.cookie('https://www.douyin.com');
        if (c.contains('ttwid=') && c.contains('__ac_signature=')) {
          _cookie = c;
          if (!_ready.isCompleted) _ready.complete();
          debugPrint('[cookie] ready, ${c.split(';').length} 项');
          return;
        }
      }
      // 兜底：有 ttwid 就算（少数环境没有 __ac_signature）
      final c = await DeviceBridge.cookie('https://www.douyin.com');
      if (c.contains('ttwid=')) {
        _cookie = c;
        if (!_ready.isCompleted) _ready.complete();
        return;
      }
      _error = '没拿到 ttwid，页面可能没加载完';
      if (!_ready.isCompleted) _ready.complete();
    } catch (e) {
      _error = '$e';
      if (!_ready.isCompleted) _ready.complete();
    } finally {
      _booting = false;
    }
  }

  /// 等 cookie 就绪（最多 15 秒）
  Future<bool> ensureReady() async {
    if (isReady) return true;
    try {
      await _ready.future.timeout(const Duration(seconds: 15));
    } catch (_) {}
    return isReady;
  }

  /// 登录后刷新 cookie
  Future<void> refresh() async {
    await DeviceBridge.flush();
    final c = await DeviceBridge.cookie('https://www.douyin.com');
    if (c.isNotEmpty) _cookie = c;
    final vc = _vc;
    if (vc != null) {
      try {
        await vc.reload();
        await Future<void>.delayed(const Duration(seconds: 2));
        await DeviceBridge.flush();
        final c2 = await DeviceBridge.cookie('https://www.douyin.com');
        if (c2.isNotEmpty) _cookie = c2;
      } catch (_) {}
    }
  }

  /// 有 sessionid 才算登录
  bool get loggedIn =>
      _cookie.contains('sessionid=') || _cookie.contains('sid_tt=');
}
