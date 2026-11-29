import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../data/api/device_bridge.dart';
import '../../state/auth_state.dart';

import '../../core/theme/app_colors.dart';

/// 在 App 内打开抖音网页版登录。扫码或手机号都行，
/// 登录成功把 cookie 推给桥，桥再用它去请求接口。
class DouyinLoginPage extends StatefulWidget {
  const DouyinLoginPage({super.key, this.bridgeUrl = ''});

  final String bridgeUrl;

  @override
  State<DouyinLoginPage> createState() => _DouyinLoginPageState();
}

class _DouyinLoginPageState extends State<DouyinLoginPage> {
  late final WebViewController _web = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setUserAgent(
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
    )
    ..setNavigationDelegate(NavigationDelegate(
      onPageFinished: (_) => _check(),
    ))
    ..loadRequest(Uri.parse('https://m.douyin.com/'));

  Timer? _timer;
  bool _busy = false;
  String _hint = '登录抖音';

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _check());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _check() async {
    if (_busy) return;

    // 原生 CookieManager 拿得到 HttpOnly 的 sessionid，webview_flutter 的
    // getCookies 在不同版本里签名不一致，直接用原生更省事。
    final raw = await DeviceBridge.cookie('https://www.douyin.com');
    final map = <String, String>{};
    for (final kv in raw.split(';')) {
      final t = kv.trim();
      final i = t.indexOf('=');
      if (i > 0) map[t.substring(0, i)] = t.substring(i + 1);
    }
    final logged = map.keys.any(
      (k) => k == 'sessionid' || k == 'sessionid_ss' || k == 'sid_tt',
    );
    if (!logged) return;

    _busy = true;
    _timer?.cancel();
    if (mounted) setState(() => _hint = '登录成功，正在同步给桥…');

    final cookieStr = map.entries.map((e) => '${e.key}=${e.value}').join('; ');
    if (widget.bridgeUrl.isEmpty) {
      await context.read<AuthState>().markLoggedIn();
      if (!mounted) return;
      Navigator.of(context).pop(true);
      return;
    }
    try {
      final dio = Dio(BaseOptions(
        baseUrl: widget.bridgeUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 20),
      ));
      final r =
          await dio.post<dynamic>('/auth/cookies', data: {'cookie': cookieStr});
      final ok = (r.data as Map?)?['status_code'] == 0;
      if (!mounted) return;
      if (ok) {
        await context.read<AuthState>().markLoggedIn();
        if (!mounted) return;
        Navigator.of(context).pop(true);
      } else {
        await context.read<AuthState>().markLoggedIn();
        if (!mounted) return;
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      // 桥没跑也不影响：cookie 已经在本机 WebView 里了
      await context.read<AuthState>().markLoggedIn();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_hint, style: const TextStyle(fontSize: 14)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            onPressed: _check,
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _web),
          if (_busy)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                  minHeight: 2, color: AppColors.douyinRed),
            ),
        ],
      ),
    );
  }
}
