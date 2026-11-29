import 'package:dio/dio.dart';

/// 一次已签名的请求（path + query + 需要带的 Header）
class SignedRequest {
  final String path;
  final Map<String, dynamic> query;
  final Map<String, String> headers;

  const SignedRequest({
    required this.path,
    required this.query,
    required this.headers,
  });
}

/// 抖音风控签名抽象。
///
/// 抖音 H5/APP 接口要靠 X-Bogus / a_bogus / msToken / ttwid / s_v_web_id 等参数才放行，
/// 这些值由端上 JS 或 so 里的算法生成。第三方客户端把这一步抽成可插拔实现：
///  - [HostedSigner]：把参数丢给自建签名服务（推荐，算法一改只动服务端）
///  - [NoopSigner]：只补设备类静态参数，用于公开的少量开放接口
abstract class Signer {
  Future<SignedRequest> sign(String path, Map<String, dynamic> query);
}

/// 自建签名服务：POST {signBaseUrl}/sign
/// 请求 {path, query} → 响应 {query: {...}, headers: {...}}
class HostedSigner implements Signer {
  final String baseUrl;
  final String deviceId;
  final Dio _dio;
  final Map<String, String> _cookie;

  HostedSigner({
    required this.baseUrl,
    required this.deviceId,
    Map<String, String> cookie = const {},
  })  : _cookie = Map.of(cookie),
        _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 8),
            receiveTimeout: const Duration(seconds: 8),
          ),
        );

  @override
  Future<SignedRequest> sign(String path, Map<String, dynamic> query) async {
    final res = await _dio.post<Map<String, dynamic>>(
      '/sign',
      data: {
        'path': path,
        'query': query,
        'device_id': deviceId,
        'cookie': _cookie,
      },
    );
    final data = res.data ?? const <String, dynamic>{};
    final signedQuery =
        (data['query'] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};
    final headers =
        (data['headers'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ??
            <String, String>{};
    return SignedRequest(
      path: path,
      query: {...query, ...signedQuery},
      headers: {
        'User-Agent': _ua,
        'Referer': 'https://www.douyin.com/',
        ...headers,
      },
    );
  }

  static const String _ua =
      'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';
}

/// 不带动态签名的实现：只补静态设备参数。
class NoopSigner implements Signer {
  final String deviceId;
  NoopSigner(this.deviceId);

  @override
  Future<SignedRequest> sign(String path, Map<String, dynamic> query) async {
    final now = DateTime.now().millisecondsSinceEpoch.toString();
    return SignedRequest(
      path: path,
      query: {
        ...query,
        'device_platform': 'webapp',
        'aid': '6383',
        'channel': 'channel_pc_web',
        'pc_client_type': '1',
        'version_code': '170400',
        'version_name': '17.4.0',
        'cookie_enabled': 'true',
        'screen_width': '1080',
        'screen_height': '2340',
        'browser_language': 'zh-CN',
        'browser_platform': 'Android',
        'browser_name': 'Chrome',
        'browser_version': '120.0.0.0',
        'engine_name': 'Blink',
        'os_name': 'Android',
        'os_version': '13',
        'platform': 'PC',
        'downlink': '10',
        'effective_type': '4g',
        'round_trip_time': '50',
        'msToken': '',
        'ts': now,
      },
      headers: {
        'User-Agent': HostedSigner._ua,
        'Referer': 'https://www.douyin.com/',
      },
    );
  }
}
