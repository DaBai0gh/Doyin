import 'package:flutter/services.dart';

/// 和 Android 原生打交道的通道，目前只有读 cookie。
class DeviceBridge {
  DeviceBridge._();
  static const _ch = MethodChannel('douying/device');

  /// 读 WebView 里某个域名下的 cookie 头，拿不到就返回空串。
  static Future<String> cookie(String url) async {
    try {
      final v = await _ch.invokeMethod<String>('cookie', {'url': url});
      return v ?? '';
    } catch (_) {
      return '';
    }
  }

  /// 诊断用：WebView 包名/版本、cookie 开关
  static Future<Map<String, dynamic>> webviewInfo() async {
    try {
      final v = await _ch.invokeMethod<dynamic>('webviewInfo');
      return (v as Map?)?.cast<String, dynamic>() ?? {};
    } catch (_) {
      return {};
    }
  }

  static Future<void> flush() async {
    try {
      await _ch.invokeMethod('flush');
    } catch (_) {}
  }
}
