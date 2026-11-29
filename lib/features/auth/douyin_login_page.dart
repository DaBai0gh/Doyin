import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../data/api/device_bridge.dart';
import '../../data/api/cookie_provider.dart';
import '../../state/auth_state.dart';

/// App 内登录：打开抖音移动版，扫码/手机号都行。
/// 登录成功后把 cookie 交给引擎并重载，回到首页就能刷。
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
      '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36',
    )
    ..setNavigationDelegate(NavigationDelegate(
      onPageFinished: (_) => _check(),
    ))
    // 抖音移动版，登录入口在「我的」里
    ..loadRequest(Uri.parse('https://www.douyin.com/?recommend=1'));

  Timer? _timer;
  bool _busy = false;
  String _hint = '登录抖音';
  int _tries = 0;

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

  static const _loginKeys = [
    'sessionid',
    'sessionid_ss',
    'sid_tt',
    'passport_csrf_token',
    'uid_tt',
  ];

  Future<void> _check() async {
    if (_busy) return;
    _tries++;
    if (mounted && _tries % 5 == 0) {
      setState(() => _hint = '还在等你登录…（第 ${_tries ~/ 5} 次检查）');
    }

    final raw = await DeviceBridge.cookie('https://www.douyin.com');
    final map = <String, String>{};
    for (final kv in raw.split(';')) {
      final t = kv.trim();
      final i = t.indexOf('=');
      if (i > 0) map[t.substring(0, i)] = t.substring(i + 1);
    }
    final logged = _loginKeys.any((k) => (map[k] ?? '').isNotEmpty);
    if (!logged) return;

    _busy = true;
    _timer?.cancel();
    if (mounted) setState(() => _hint = '登录成功，正在同步…');

    // 让 cookie 落盘，引擎那边才读得到
    await DeviceBridge.flush();

    // 重新加载引擎页面，带上登录态
    try {
      await CookieProvider.instance.refresh();
    } catch (_) {}

    if (widget.bridgeUrl.isNotEmpty) {
      try {
        final dio = Dio(BaseOptions(
          baseUrl: widget.bridgeUrl,
          connectTimeout: const Duration(seconds: 6),
          receiveTimeout: const Duration(seconds: 15),
        ));
        await dio.post<dynamic>('/auth/cookies', data: {'cookie': raw});
      } catch (_) {
        // 桥没跑无所谓，本机引擎已经能用
      }
    }

    if (!mounted) return;
    final auth = context.read<AuthState>();
    await auth.markLoggedIn(nick: map['nickname']);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_hint, style: const TextStyle(fontSize: 14)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            tooltip: '手动检查登录状态',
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
          // 底部提示条：告诉用户点哪里登录
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                color: Colors.black.withOpacity(0.75),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline,
                        size: 15, color: AppColors.textTertiary),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        '点页面右上角「登录」，扫码或手机号登录，完成后自动返回',
                        style: TextStyle(
                            fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ),
                    TextButton(
                      onPressed: _check,
                      child:
                          const Text('已完成', style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
