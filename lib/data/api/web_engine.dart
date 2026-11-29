import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// App 内置的请求引擎：一个藏在页面里的 WebView 停在 douyin.com，
/// 所有接口都在那个页面里 fetch，签名和 cookie 都由网页自己处理。
class WebEngine {
  WebEngine._();
  static final WebEngine instance = WebEngine._();

  WebViewController? _vc;
  final Completer<void> _ready = Completer<void>();
  final Map<int, Completer<String>> _pending = {};
  int _seq = 0;
  String? _error;

  bool get isReady => _ready.isCompleted && _error == null;
  String? get error => _error;

  static const _js = r'''
window.__dyReq = function (id, url, method) {
  fetch(url, {
    method: method || 'GET',
    credentials: 'include',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' }
  }).then(function (r) { return r.text(); })
    .then(function (t) { DyHost.postMessage(JSON.stringify({ id: id, body: t })); })
    .catch(function (e) { DyHost.postMessage(JSON.stringify({ id: id, body: '', err: String(e) })); });
};
''';

  /// 由宿主 widget 创建 controller 后交进来
  void attach(WebViewController vc) {
    if (_vc != null) return;
    _vc = vc;
    vc.addJavaScriptChannel('DyHost', onMessageReceived: _onMessage);
  }

  Future<void> bootstrap() async {
    final vc = _vc;
    if (vc == null) throw StateError('引擎还没挂上');
    await vc.setJavaScriptMode(JavaScriptMode.unrestricted);
    await vc.loadRequest(Uri.parse('https://www.douyin.com/'));

    // 等页面就绪：document 完成 + 拿到 ttwid（游客态也有）
    for (var i = 0; i < 16; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      try {
        final ok = await vc.runJavaScriptReturningResult(
          'document.readyState === "complete" && document.cookie.indexOf("ttwid") >= 0',
        );
        if ('$ok' == 'true') break;
      } catch (_) {}
    }
    await vc.runJavaScript(_js);
    if (!_ready.isCompleted) _ready.complete();
  }

  void _onMessage(JavaScriptMessage m) {
    try {
      final j = jsonDecode(m.message) as Map<String, dynamic>;
      final id = (j['id'] as num).toInt();
      final c = _pending.remove(id);
      c?.complete('${j['body'] ?? ''}');
    } catch (e) {
      debugPrint('engine msg parse fail: $e');
    }
  }

  /// 在页面里发一次请求，返回响应文本
  Future<String> fetchRaw(String path, Map<String, dynamic> query) async {
    final vc = _vc;
    if (vc == null) throw StateError('引擎还没挂上');
    if (!_ready.isCompleted) {
      await _ready.future.timeout(const Duration(seconds: 12));
    }
    final qs = Uri(queryParameters: {
      'device_platform': 'webapp',
      'aid': '6383',
      'channel': 'channel_pc_web',
      'pc_client_type': '1',
      'version_code': '170400',
      'version_name': '17.4.0',
      'cookie_enabled': 'true',
      'platform': 'PC',
      'browser_language': 'zh-CN',
      'browser_platform': 'Win32',
      'browser_name': 'Chrome',
      'browser_version': '131.0.0.0',
      ...query.map((k, v) => MapEntry(k, '$v')),
    }).query;
    final url = 'https://www.douyin.com$path?$qs';
    final id = ++_seq;
    final c = Completer<String>();
    _pending[id] = c;
    await vc.runJavaScript('__dyReq($id, ${jsonEncode(url)});');
    return c.future.timeout(const Duration(seconds: 25), onTimeout: () {
      _pending.remove(id);
      return '';
    });
  }

  /// 登录后重载页面，让新 cookie 生效
  Future<void> reloadWithLogin() async {
    final vc = _vc;
    if (vc == null) return;
    try {
      await vc.reload();
      await Future<void>.delayed(const Duration(seconds: 3));
      await vc.runJavaScript(_js);
    } catch (_) {}
  }

  Future<Map<String, dynamic>> get(
      String path, Map<String, dynamic> query) async {
    final raw = await fetchRaw(path, query);
    if (raw.isEmpty) return const {};
    try {
      final j = jsonDecode(raw);
      return (j as Map).cast<String, dynamic>();
    } catch (_) {
      return const {};
    }
  }
}
