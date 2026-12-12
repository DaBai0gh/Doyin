import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../local/local_store.dart';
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
  String _pageTitle = '';
  String _pageUrl = '';

  bool get isReady => _cookie.contains('ttwid=');
  String get cookie => _cookie;
  String? get error => _error;
  String get pageTitle => _pageTitle;
  String get pageUrl => _pageUrl;

  // 桌面 UA：抖音 Web 端对桌面指纹放行，手机 WebView 指纹会被打回风控页
  static const ua =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

  final Map<int, Completer<String>> _pending = {};
  int _seq = 0;

  void attach(WebViewController vc) {
    _vc = vc;
    vc.addJavaScriptChannel(
      'DyFetch',
      onMessageReceived: (m) {
        try {
          final j = jsonDecode(m.message) as Map<String, dynamic>;
          final id = (j['id'] as num).toInt();
          _pending.remove(id)?.complete('${j['body'] ?? ''}');
        } catch (_) {}
      },
    );
  }

  /// 兜底通道：直接在页面里用 XHR 发请求。
  /// 页面环境的指纹和 cookie 天然一致，风控拦不住。
  Future<String> fetchInPage(String path, Map<String, dynamic> query) async {
    final vc = _vc;
    if (vc == null) return '';
    if (!isReady) await ensureReady();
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
    try {
      await vc.runJavaScript('''
(function(){
  var xhr = new XMLHttpRequest();
  xhr.open('GET', ${jsonEncode(url)}, true);
  xhr.withCredentials = true;
  xhr.onload = function(){ DyFetch.postMessage(JSON.stringify({id:$id, body:xhr.responseText})); };
  xhr.onerror = function(){ DyFetch.postMessage(JSON.stringify({id:$id, body:''})); };
  xhr.send();
})();
''');
    } catch (_) {
      _pending.remove(id);
      return '';
    }
    return c.future.timeout(const Duration(seconds: 20), onTimeout: () {
      _pending.remove(id);
      return '';
    });
  }

  static const _kCookieCache = 'cookie_cache';

  /// 启动时先吃缓存，避免每次等 WebView 跑 3~5 秒
  Future<void> loadCached() async {
    if (_cookie.isNotEmpty) return;
    try {
      final cached = await LocalStore.instance.getText(_kCookieCache);
      if (cached != null && cached.contains('ttwid=')) {
        _cookie = cached;
        if (!_ready.isCompleted) _ready.complete();
        debugPrint('[cookie] 用缓存的，秒开');
      }
    } catch (_) {}
  }

  Future<void> _saveCache() async {
    try {
      await LocalStore.instance.setText(_kCookieCache, _cookie);
    } catch (_) {}
  }

  Future<void> bootstrap() async {
    if (_booting || _ready.isCompleted) return;
    final vc = _vc;
    if (vc == null) {
      _error = 'WebView 还没挂上';
      return;
    }
    _booting = true;
    try {
      await vc.setJavaScriptMode(JavaScriptMode.unrestricted);
      // 直接进推荐页；首页默认落在「精选」，不是我们要的 feed
      await vc.loadRequest(Uri.parse('https://www.douyin.com/?recommend=1'));
      // 轮询直到 ttwid 出现（抖音 JS 生成，通常 2-5 秒）
      for (var i = 0; i < 30; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        await DeviceBridge.flush();
        final c = await DeviceBridge.cookie('https://www.douyin.com');
        if (c.contains('ttwid=') && c.contains('__ac_signature=')) {
          _cookie = c;
          await _saveCache();
          await _snapshotPage(vc);
          if (!_ready.isCompleted) _ready.complete();
          debugPrint('[cookie] ready, ${c.split(';').length} 项');
          return;
        }
      }
      // 兜底：有 ttwid 就算（少数环境没有 __ac_signature）
      final c = await DeviceBridge.cookie('https://www.douyin.com');
      await _snapshotPage(vc);
      if (c.contains('ttwid=')) {
        _cookie = c;
        await _saveCache();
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

  Future<void> _snapshotPage(WebViewController vc) async {
    try {
      final t = await vc.runJavaScriptReturningResult('document.title');
      _pageTitle = '$t'.replaceAll('"', '');
      final u = await vc.runJavaScriptReturningResult('location.href');
      _pageUrl = '$u'.replaceAll('"', '');
    } catch (_) {}
  }

  /// 等 cookie 就绪（最多 15 秒）
  /// 关键：不依赖 bootstrap 的状态机，直接实时读一次 cookie。
  /// WebView 只要加载过 douyin.com，ttwid 就已经在 CookieManager 里了。
  Future<bool> ensureReady() async {
    if (isReady) return true;

    for (var i = 0; i < 20; i++) {
      await DeviceBridge.flush();
      final c = await DeviceBridge.cookie('https://www.douyin.com');
      if (c.contains('ttwid=')) {
        _cookie = c;
        _error = null;
        await _saveCache();
        if (!_ready.isCompleted) _ready.complete();
        return true;
      }
      if (i == 0 && !_booting) bootstrap();
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    // 最后再读一次
    final c = await DeviceBridge.cookie('https://www.douyin.com');
    if (c.contains('ttwid=')) {
      _cookie = c;
      if (!_ready.isCompleted) _ready.complete();
      return true;
    }
    if (!_ready.isCompleted) _ready.complete();
    return false;
  }

  /// 给 UI 用的状态描述
  String get statusText {
    if (_error != null) return '启动失败：$_error';
    if (_cookie.isEmpty) return '还没拿到 cookie';
    final hasT = _cookie.contains('ttwid=');
    final hasS = _cookie.contains('__ac_signature=');
    return 'cookie ${_cookie.split(';').length} 项 · ttwid=${hasT ? "有" : "缺"} · ac_signature=${hasS ? "有" : "缺"}';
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

  /// 登录判定：sessionid / sessionid_ss / sid_tt 任一存在即视为已登录。
  /// 抖音不同端的 cookie 名不一样，只看一个会误判成未登录。
  bool get hasSession =>
      _cookie.contains('sessionid=') ||
      _cookie.contains('sessionid_ss=') ||
      _cookie.contains('sid_tt=');

  /// 兼容旧调用点
  bool get loggedIn => hasSession;

  /// 从 WebView 重新读一次 cookie（登录成功、切换账号后调用）
  Future<void> refreshFromWebView() async {
    await DeviceBridge.flush();
    final c = await DeviceBridge.cookie('https://www.douyin.com');
    if (c.isNotEmpty) {
      _cookie = c;
      _error = null;
      await _saveCache();
      if (!_ready.isCompleted) _ready.complete();
    }
  }

  /// 退出登录：内存 + 本地缓存 + WebView 的 cookie 都清。
  /// 返回是否连 WebView 也清成功了（清不掉时上层要如实提示）。
  Future<bool> clear() async {
    _cookie = '';
    _error = null;
    _pageTitle = '';
    _pageUrl = '';
    try {
      await LocalStore.instance.setText(_kCookieCache, '');
    } catch (_) {}
    var webCleared = false;
    try {
      await WebViewCookieManager().clearCookies();
      await DeviceBridge.flush();
      final left = await DeviceBridge.cookie('https://www.douyin.com');
      webCleared =
          !RegExp(r'(?:^|;\s*)(?:sessionid|sessionid_ss|sid_tt)=([^;]+)')
              .hasMatch(left);
      if (!webCleared) {
        // WebView 清不干净：本地已经清了，如实告诉上层
        debugPrint('[cookie] WebView cookie 没清掉，已清本地');
      }
    } catch (e) {
      debugPrint('[cookie] 清 WebView cookie 失败：$e');
    }
    return webCleared;
  }

  /// 诊断用：只看有没有、多长，不打印 cookie 值本身
  Future<String> describeSession() async {
    final c = _cookie.isEmpty
        ? await DeviceBridge.cookie('https://www.douyin.com')
        : _cookie;
    int len(String name) {
      final m = RegExp('(?:^|;\\s*)$name=([^;]*)').firstMatch(c);
      return m == null ? 0 : (m.group(1) ?? '').length;
    }

    String mark(int n) => n == 0 ? '缺' : '有($n)';
    return 'sessionid=${mark(len('sessionid'))} · '
        'sessionid_ss=${mark(len('sessionid_ss'))} · '
        'sid_tt=${mark(len('sid_tt'))} · '
        'ttwid=${mark(len('ttwid'))} · '
        'ac_signature=${mark(len('__ac_signature'))} · '
        '登录态=${hasSession ? '已登录' : '未登录'}';
  }
}
