import '../../widgets/app_icon.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../data/api/cookie_provider.dart';
import '../../data/api/device_bridge.dart';

/// 把隐藏引擎那个 WebView 直接显示出来，看它到底加载了什么。
/// 卡住的时候截这里给我最快。
class EnginePreviewPage extends StatefulWidget {
  const EnginePreviewPage({super.key});

  @override
  State<EnginePreviewPage> createState() => _EnginePreviewPageState();
}

class _EnginePreviewPageState extends State<EnginePreviewPage> {
  late final WebViewController _vc = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setUserAgent(CookieProvider.ua)
    ..setNavigationDelegate(NavigationDelegate(
      onPageStarted: (u) => setState(() => _status = '加载中: $u'),
      onPageFinished: (u) => setState(() => _status = '完成: $u'),
      onWebResourceError: (e) =>
          setState(() => _status = '加载出错: ${e.description} (${e.errorCode})'),
    ))
    ..loadRequest(Uri.parse('https://www.douyin.com/'));

  String _status = '准备加载';
  String _cookieInfo = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) => _probe());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _probe() async {
    final c = await DeviceBridge.cookie('https://www.douyin.com');
    String title = '';
    try {
      final t = await _vc.runJavaScriptReturningResult('document.title');
      title = '$t'.replaceAll('"', '');
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _cookieInfo =
          '页面标题: ${title.isEmpty ? "（空）" : title}\nCookie: ${c.isEmpty ? "（空）" : "${c.split(';').length} 项"}\nttwid: ${c.contains("ttwid=") ? "有" : "缺"}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('引擎页面（诊断用）'),
        actions: [
          IconButton(
            icon: const AppIcon(AppIcons.refresh, size: 20),
            onPressed: () => _vc.reload(),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppColors.surface,
            padding: const EdgeInsets.all(T.x3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_status,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                Text(_cookieInfo,
                    style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.5,
                        color: AppColors.textTertiary)),
              ],
            ),
          ),
          Expanded(child: WebViewWidget(controller: _vc)),
        ],
      ),
    );
  }
}
