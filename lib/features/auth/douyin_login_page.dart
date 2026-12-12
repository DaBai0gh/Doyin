import '../../widgets/app_icon.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../data/api/cookie_provider.dart';
import '../../data/api/device_bridge.dart';
import '../../state/auth_state.dart';

/// 登录：用桌面 UA 打开抖音（只有桌面版才有登录入口），
/// 自动点右上角「登录」弹出二维码，用抖音 App 扫码。
class DouyinLoginPage extends StatefulWidget {
  const DouyinLoginPage({super.key});

  @override
  State<DouyinLoginPage> createState() => _DouyinLoginPageState();
}

class _DouyinLoginPageState extends State<DouyinLoginPage> {
  late final WebViewController _web = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setUserAgent(CookieProvider.ua)
    ..setNavigationDelegate(
      NavigationDelegate(
        onPageFinished: (_) async {
          await _openLoginBox();
          _check();
        },
      ),
    )
    ..loadRequest(Uri.parse('https://www.douyin.com/'));

  Timer? _timer;
  bool _busy = false;
  String _hint = '正在打开登录…';
  bool _clicked = false;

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

  /// 自动点右上角「登录」，并把页面缩放到适合手机
  Future<void> _openLoginBox() async {
    if (_clicked) return;
    try {
      await _web.runJavaScript('''
(function(){
  // 缩放，让桌面版在手机上能看全
  var vp = document.querySelector('meta[name=viewport]');
  if (!vp) { vp = document.createElement('meta'); vp.name='viewport'; document.head.appendChild(vp); }
  vp.content = 'width=device-width, initial-scale=0.42, maximum-scale=1.0, user-scalable=no';
})();
''');
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      // 找到「登录」并点击
      final ok = await _web.runJavaScriptReturningResult('''
(function(){
  var els = document.querySelectorAll('div,span,a,button');
  for (var i=0;i<els.length;i++){
    var t=(els[i].innerText||'').trim();
    if (t==='登录' && els[i].offsetParent){
      var r=els[i].getBoundingClientRect();
      if (r.width>0 && r.height>0){ els[i].click(); return 'clicked'; }
    }
  }
  return 'none';
})();
''');
      _clicked = true;
      if (mounted) {
        setState(() => _hint =
            '$ok' == 'clicked' ? '用抖音 App 扫二维码' : '点右上角「登录」，再用抖音 App 扫码');
      }
    } catch (_) {
      if (mounted) setState(() => _hint = '点页面右上角「登录」');
    }
  }

  Future<void> _check() async {
    if (_busy) return;
    final raw = await DeviceBridge.cookie('https://www.douyin.com');
    final hasSession = raw.contains('sessionid=') ||
        raw.contains('sessionid_ss=') ||
        raw.contains('sid_tt=');
    if (!hasSession) return;

    _busy = true;
    _timer?.cancel();
    if (mounted) setState(() => _hint = '登录成功，正在同步登录态…');
    try {
      // 顺序很重要：flush 落盘 → 重新读 cookie → 判定 → 通知全树
      await DeviceBridge.flush();
      await CookieProvider.instance.refreshFromWebView();
      if (!mounted) return;
      final auth = context.read<AuthState>();
      await auth.markLoggedIn();
      if (!auth.loggedIn) {
        // 读回来说没有 session，就不算登录成功，别把人留在半登录状态
        if (mounted) {
          setState(() {
            _busy = false;
            _hint = '没读到登录态，在网页里再确认一次已登录';
          });
          _timer = Timer.periodic(const Duration(seconds: 2), (_) => _check());
        }
        return;
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _hint = '同步失败，正在继续检查登录状态';
        });
        _timer = Timer.periodic(const Duration(seconds: 2), (_) => _check());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(_hint, style: const TextStyle(fontSize: 14)),
        actions: [
          IconButton(
            icon: const AppIcon(AppIcons.refresh, size: 20),
            tooltip: '重新打开登录框',
            onPressed: () {
              _clicked = false;
              _web.reload();
            },
          ),
          IconButton(
            icon: const AppIcon(AppIcons.check, size: 20),
            tooltip: '我已登录',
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
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: T.x4, vertical: T.x3),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.85),
                  border: Border(
                    top: BorderSide(color: Colors.white.withOpacity(0.1)),
                  ),
                ),
                child: Row(
                  children: [
                    const AppIcon(AppIcons.qr_code_2,
                        size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: T.x2),
                    const Expanded(
                      child: Text(
                        '手机抖音 → 扫一扫 → 扫上方二维码',
                        style: TextStyle(
                            fontSize: 11.5, color: AppColors.textSecondary),
                      ),
                    ),
                    TextButton(
                      onPressed: _check,
                      child:
                          const Text('已扫码', style: TextStyle(fontSize: 12.5)),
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
