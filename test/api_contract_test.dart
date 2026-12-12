import 'package:flutter_test/flutter_test.dart';
import 'package:douying/data/api/douyin_raw.dart';

void main() {
  test('video id is encoded in the playback endpoint', () {
    final result = Uri.parse(Raw.playUrlFromUri('a+b &c'));
    expect(result.host, 'www.douyin.com');
    expect(result.queryParameters['video_id'], 'a+b &c');
  });

  test('play endpoint is preferred to a temporary direct CDN link', () {
    final v = Raw.video({
      'aweme_id': 'video',
      'video': {
        'play_addr': {
          'uri': 'video-id',
          'url_list': ['https://example.invalid/temporary']
        }
      },
      'author': {'uid': 'u'},
    });
    final uri = Uri.parse(v.playUrl);
    expect(uri.path, '/aweme/v1/play/');
    expect(uri.queryParameters['video_id'], 'video-id');
  });
}
