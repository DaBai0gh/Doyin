import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/app_colors.dart';

/// 在 App 内打开抖音网页版登录。扫码或手机号都行，
/// 登录成功把 cookie 推给桥，桥再用它去请求接口。
class DouyinLoginPage extends StatefulWidget {
  const DouyinLoginPage({super.key, required this.bridgeUrl});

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
    ..loadRequest(Uri.parse('https://www.douyin.com/'));

  Timer? _timer;
  bool _busy = false;
  String _hint = '扫码或用手机号登录';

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
    final cookies = await WebViewCookieManager()
        .getCookies(domain: Uri.parse('https://www.douyin.com'));
    final map = <String, String>{};
    for (final c in cookies) {
      if (c.name.isNotEmpty) map[c.name] = c.value;
    }
    final logged = map.keys.any(
      (k) => k == 'sessionid' || k == 'sessionid_ss' || k == 'sid_tt',
    );
    if (!logged) return;

    _busy = true;
    _timer?.cancel();
    if (mounted) setState(() => _hint = '登录成功，正在同步给桥…');

    final cookieStr = map.entries.map((e) => '${e.key}=${e.value}').join('; ');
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
        Navigator.of(context).pop(true);
      } else {
        _busy = false;
        setState(() => _hint = '桥返回失败：${jsonEncode(r.data).substring(0, 80)}');
      }
    } catch (e) {
      _busy = false;
      setState(() => _hint = '桥没响应（${widget.bridgeUrl}）：$e');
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
