/// 运行模式
/// - mock：完全离线，本地假数据 + 公开示例视频，开箱即跑，用来验收 UI/交互
/// - live：走真实抖音接口，需要自备签名服务（见 docs/SIGNING.md）
enum RunMode { mock, live, bridge }

class Env {
  Env._();

  /// 默认离线模式，改成 RunMode.live 即切真实接口
  static const RunMode mode = RunMode.mock;

  /// 自建签名服务地址（返回 X-Bogus / a_bogus / msToken）
  static const String signBaseUrl = 'http://127.0.0.1:8080';

  /// 本地桥接服务（tools/douyin-bridge）地址；手机连同一 Wi-Fi 时填电脑内网 IP
  static const String bridgeBaseUrl = 'http://192.168.1.100:8080';

  /// 抖音 H5 端 UA（live 模式用）
  static const String mobileUa =
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  static const Duration connectTimeout = Duration(seconds: 12);
  static const Duration receiveTimeout = Duration(seconds: 20);
}
