import 'package:flutter/services.dart';

/// Android cookie、系统分享和下载通道。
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

  static Future<void> shareText(String text) =>
      _ch.invokeMethod<void>('shareText', {'text': text});

  /// 返回是否成功交给系统打开；失败说明没有应用能处理这个链接。
  static Future<bool> openUrl(String url) async {
    try {
      await _ch.invokeMethod<void>('openUrl', {'url': url});
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 返回系统下载任务编号；最终结果由下载通知显示。
  static Future<int?> downloadVideo(String url, String id, String ua) =>
      _ch.invokeMethod<int>('downloadVideo', {'url': url, 'id': id, 'ua': ua});

  static Future<void> flush() async {
    try {
      await _ch.invokeMethod('flush');
    } catch (_) {}
  }
}
