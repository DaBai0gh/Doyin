/// webview：App 内置引擎，装完登录就能用（默认）
/// bridge：跑 tools/douyin-bridge 的桥
/// live：自己的签名服务
enum RunMode { webview, bridge, live }

class Env {
  Env._();

  static const RunMode mode = RunMode.webview;

  /// 自建签名服务地址（返回 X-Bogus / a_bogus / msToken）
  static const String signBaseUrl = 'http://127.0.0.1:8080';

  /// 本地桥接服务（tools/douyin-bridge）地址；手机连同一 Wi-Fi 时填电脑内网 IP
  static const String bridgeBaseUrl = 'http://127.0.0.1:8080';

  /// 抖音 H5 端 UA（live 模式用）
  static const String mobileUa =
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  static const Duration connectTimeout = Duration(seconds: 12);
  static const Duration receiveTimeout = Duration(seconds: 20);
}
