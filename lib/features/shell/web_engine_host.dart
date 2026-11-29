import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../data/api/cookie_provider.dart';

/// 隐藏的 WebView：只用来让抖音页面跑 JS 生成 cookie。
/// 请求不走它，走 Dio（见 DioDouyinApi）。
class WebEngineHost extends StatefulWidget {
  const WebEngineHost({super.key});

  @override
  State<WebEngineHost> createState() => _WebEngineHostState();
}

class _WebEngineHostState extends State<WebEngineHost> {
  final WebViewController _vc = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setUserAgent(CookieProvider.ua);

  @override
  void initState() {
    super.initState();
    CookieProvider.instance.attach(_vc);
    CookieProvider.instance.bootstrap();
  }

  @override
  Widget build(BuildContext context) {
    // 给足尺寸避免部分机型限制 JS，但完全透明且不接手势
    return IgnorePointer(
      child: Opacity(
        opacity: 0,
        child: SizedBox(
            width: 160, height: 160, child: WebViewWidget(controller: _vc)),
      ),
    );
  }
}
