import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../data/api/cookie_provider.dart';

/// 隐藏 WebView：只用来跑抖音页面 JS 生成 cookie。
/// 不能用 Opacity(0)——Android 平台视图完全不可见时可能不渲染、不执行 JS，
/// 这里改成「移到屏幕外 + 极低透明度」，保证它真的在渲染。
class WebEngineHost extends StatefulWidget {
  const WebEngineHost({super.key});

  @override
  State<WebEngineHost> createState() => _WebEngineHostState();
}

class _WebEngineHostState extends State<WebEngineHost> {
  final WebViewController _vc = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setUserAgent(CookieProvider.ua)
    ..setBackgroundColor(const Color(0x00000000));

  @override
  void initState() {
    super.initState();
    CookieProvider.instance.attach(_vc);
    CookieProvider.instance.bootstrap();
  }

  @override
  Widget build(BuildContext context) {
    // 移到屏幕左侧外面：保持真实渲染，又不挡用户
    return Positioned(
      left: -360,
      top: 0,
      child: IgnorePointer(
        child: SizedBox(
          width: 340,
          height: 640,
          child: WebViewWidget(controller: _vc),
        ),
      ),
    );
  }
}
