import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../data/api/web_engine.dart';

/// 1x1 的隐形 WebView，所有接口请求都在它里面发。
class WebEngineHost extends StatefulWidget {
  const WebEngineHost({super.key});

  @override
  State<WebEngineHost> createState() => _WebEngineHostState();
}

class _WebEngineHostState extends State<WebEngineHost> {
  final WebViewController _vc = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setUserAgent(
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36',
    );

  @override
  void initState() {
    super.initState();
    WebEngine.instance.attach(_vc);
    WebEngine.instance.bootstrap().catchError((e) {
      debugPrint('engine bootstrap failed: $e');
    });
  }

  @override
  Widget build(BuildContext context) {
    // 太小有的机型会限制渲染/JS，给个 120x120 但完全透明
    return IgnorePointer(
      child: Opacity(
        opacity: 0,
        child: SizedBox(
            width: 120, height: 120, child: WebViewWidget(controller: _vc)),
      ),
    );
  }
}
