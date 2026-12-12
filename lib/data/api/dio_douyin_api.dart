import 'dart:convert';

import 'package:dio/dio.dart';

import '../../core/constants.dart';
import '../models/comment.dart';
import '../models/live.dart';
import '../models/message.dart';
import '../models/paged.dart';
import '../models/search.dart';
import '../models/user.dart';
import '../models/video.dart';
import 'cookie_provider.dart';
import 'douyin_api.dart';
import 'douyin_raw.dart';

/// App 内直连：Dio + WebView 养的 cookie。不依赖任何外部程序。
class DioDouyinApi extends DouyinApi {
  DioDouyinApi({CookieProvider? cookies})
      : _cookies = cookies ?? CookieProvider.instance,
        _dio = Dio(BaseOptions(
          baseUrl: 'https://www.douyin.com',
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 25),
          headers: {
            'User-Agent': CookieProvider.ua,
            'Referer': 'https://www.douyin.com/',
            'Accept': 'application/json, text/plain, */*',
            'Accept-Language': 'zh-CN,zh;q=0.9,en;q=0.8',
            'Connection': 'keep-alive',
            'Origin': 'https://www.douyin.com',
            'Sec-Fetch-Dest': 'empty',
            'Sec-Fetch-Mode': 'cors',
            'Sec-Fetch-Site': 'same-origin',
          },
        ));

  final CookieProvider _cookies;
  final Dio _dio;

  static Map<String, dynamic> _m(dynamic v) =>
      (v as Map?)?.cast<String, dynamic>() ?? const {};
  static List<dynamic> _l(dynamic v) => (v as List?) ?? const [];

  Map<String, dynamic> _base() => {
        'device_platform': 'webapp',
        'aid': '6383',
        'channel': 'channel_pc_web',
        'pc_client_type': '1',
        'version_code': '170400',
        'version_name': '17.4.0',
        'cookie_enabled': 'true',
        'platform': 'PC',
        'browser_language': 'zh-CN',
        'browser_platform': 'Win32',
        'browser_name': 'Chrome',
        'browser_version': '131.0.0.0',
      };

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, dynamic> q, {
    String method = 'GET',
  }) async {
    try {
      return await _getInner(path, q, method: method);
    } on DioException catch (e) {
      // 把 Dio 的原始异常翻译成人话
      final code = e.response?.statusCode;
      throw DouyinException(switch (code) {
        404 => '接口不存在（$path）',
        403 => '被抖音拒绝访问（403）',
        429 => '请求太频繁，等会儿再试',
        null => '网络连接失败，检查一下网络',
        _ => '请求失败（HTTP $code）',
      });
    }
  }

  Future<Map<String, dynamic>> _getInner(
    String path,
    Map<String, dynamic> q, {
    String method = 'GET',
  }) async {
    final ready = await _cookies.ensureReady();
    if (!ready) {
      throw DouyinException('还没拿到抖音 cookie（${_cookies.statusText}）');
    }
    try {
      return await _getDirect(path, q, method: method);
    } on DouyinException catch (e) {
      // 状态变更请求结果不明时不能自动重放，以免重复提交。
      if (method != 'GET' ||
          path.contains('/commit/') ||
          path.contains('/collect/') ||
          path.contains('/send/') ||
          path.contains('/publish/') ||
          path.contains('/digg/') ||
          path.contains('/delete/') ||
          path.contains('/dislike/')) rethrow;
      // 只读请求被拦截时，尝试页面内 XHR。
      if (!e.message.contains('不是 JSON') &&
          !e.message.contains('status_code=')) {
        rethrow;
      }
      final raw = await _cookies.fetchInPage(path, q);
      final j = Raw.jsonOrNull(raw);
      if (j != null) {
        final code = j['status_code'];
        if (code is int && code != 0) {
          throwStatusCode(code, j['status_msg']?.toString(), path);
        }
        return j;
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _getDirect(
    String path,
    Map<String, dynamic> q, {
    String method = 'GET',
  }) async {
    final res = await _dio.request<dynamic>(
      path,
      queryParameters: {..._base(), ...q},
      options: Options(
        method: method,
        headers: {'Cookie': _cookies.cookie},
        responseType: ResponseType.plain,
      ),
    );
    final data = res.data;
    Map<String, dynamic>? j;
    if (data is Map<String, dynamic>) {
      j = data;
    } else if (data is String) {
      j = Raw.jsonOrNull(data);
    }
    if (j != null) {
      final code = j['status_code'];
      if (code is int && code != 0) {
        throwStatusCode(code, j['status_msg']?.toString(), path);
      }
      return j;
    }
    // 不是 JSON：大概率是被风控页拦了，把开头内容带出来方便定位
    final head = (data is String ? data : '$data').trim();
    throw DouyinException(
        '响应不是 JSON（开头: ${head.length > 80 ? head.substring(0, 80) : head}）');
  }

  PageResult<VideoItem> _videos(Map<String, dynamic> j, String key) {
    final list = _l(j['aweme_list']).map(Raw.video).toList();
    return PageResult(
      items: list,
      cursor: j[key]?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<VideoItem>> feed({
    required FeedType type,
    String? cursor,
    int count = Const.pageSize,
  }) async {
    if (type == FeedType.following) {
      // 注意：两条路径都只能按公开的 Web 端结构推断，本机无法实测。
      // 先试 `/aweme/v1/web/follow/feed/`（Web 端「关注」流的实际路径），
      // 404/不存在再回退旧路径，避免一上来就报死。
      const primary = '/aweme/v1/web/follow/feed/';
      const legacy = '/aweme/v1/web/feed/follow/';
      final params = <String, dynamic>{
        'count': count,
        'max_cursor': cursor ?? 0,
        'refresh_index': 1,
        'type': 0,
        'min_cursor': 0,
        'pull_type': 1,
      };
      try {
        final j = await _get(primary, params, method: 'POST');
        return _videos(j, 'max_cursor');
      } on DouyinAuthException {
        rethrow; // 登录态问题不用换路径重试
      } on DouyinException catch (first) {
        try {
          final j = await _get(legacy, params, method: 'POST');
          return _videos(j, 'max_cursor');
        } on DouyinAuthException {
          rethrow;
        } on DouyinException {
          throw DouyinException(
            '关注流接口返回 404，可能是接口变更（已尝试 $primary 与 $legacy；'
            '首个错误：${first.message}）',
          );
        }
      }
    }
    // 游客态每次只回 2~6 条，靠 refresh_index 递增拿新的
    final j = await _get('/aweme/v1/web/tab/feed/', {
      'count': count,
      'refresh_index': cursor == null ? 1 : (int.tryParse(cursor) ?? 1) + 1,
      'tag_id': '',
      'refer_id': '',
      'gps_access': 0,
      'address_book_access': 0,
    });
    final page = _videos(j, 'max_cursor');
    // 游客态 has_more 不可靠，自己按"能拿到东西就继续"处理
    return PageResult(
      items: page.items,
      cursor: '${cursor == null ? 1 : (int.tryParse(cursor) ?? 1) + 1}',
      hasMore: page.items.isNotEmpty,
    );
  }

  @override
  Future<VideoItem> videoDetail(String awemeId) async {
    final j = await _get('/aweme/v1/web/aweme/detail/', {'aweme_id': awemeId});
    return Raw.video(j['aweme_detail']);
  }

  @override
  Future<VideoItem> likeVideo(String awemeId, bool like) async {
    await _get('/aweme/v1/web/commit/item/digg/', {
      'aweme_id': awemeId,
      'type': like ? 1 : 0,
    });
    return videoDetail(awemeId);
  }

  @override
  Future<VideoItem> collectVideo(String awemeId, bool collect) async {
    await _get('/aweme/v1/web/aweme/collect/', {
      'aweme_id': awemeId,
      'action': collect ? 1 : 0,
    });
    return videoDetail(awemeId);
  }

  @override
  Future<Comment> likeComment(String commentId, bool like) async {
    await _get('/aweme/v1/web/comment/digg/',
        {'cid': commentId, 'type': like ? 1 : 0});
    return Comment(
      id: commentId,
      awemeId: '',
      text: '',
      user: const User(uid: '', nickname: '', avatar: ''),
      createTime: DateTime.now(),
      isLiked: like,
    );
  }

  @override
  Future<User> followUser(String uid, bool follow) async {
    await _get('/aweme/v1/web/commit/follow/user/', {
      'user_id': uid,
      'sec_user_id': uid,
      'type': follow ? 1 : 0,
    });
    return userProfile(uid);
  }

  @override
  Future<void> report(String targetId, String reason) async {
    await _get('/aweme/v1/web/commit/report/',
        {'object_id': targetId, 'reason': reason});
  }

  @override
  Future<void> notInterested(String awemeId) async {
    await _get('/aweme/v1/web/commit/item/dislike/', {'aweme_id': awemeId});
  }

  @override
  Future<PageResult<Comment>> comments(String awemeId, {String? cursor}) async {
    final j = await _get(
      '/aweme/v1/web/comment/list/',
      {
        'aweme_id': awemeId,
        'cursor': cursor ?? 0,
        'count': 20,
        'item_type': 0,
      },
      method: 'POST',
    );
    return PageResult(
      items: _l(j['comments']).map(Raw.comment).toList(),
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<Comment>> replies(String awemeId, String commentId,
      {String? cursor}) async {
    final j = await _get(
      '/aweme/v1/web/comment/list/reply/',
      {
        'item_id': awemeId,
        'comment_id': commentId,
        'cursor': cursor ?? 0,
        'count': 20,
      },
      method: 'POST',
    );
    return PageResult(
      items: _l(j['comments']).map(Raw.comment).toList(),
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<Comment> postComment(String awemeId, String text,
      {String? replyToCid}) async {
    final j = await _get('/aweme/v1/web/comment/publish/', {
      'aweme_id': awemeId,
      'text': text,
      'reply_id': replyToCid ?? '',
      'text_extra': '[]',
    });
    final c = j['comment'];
    if (c == null) throw DouyinException('评论没发出去');
    return Raw.comment(c);
  }

  @override
  Future<void> deleteComment(String awemeId, String cid) async {
    await _get(
        '/aweme/v1/web/comment/delete/', {'aweme_id': awemeId, 'cid': cid});
  }

  @override
  Future<List<SuggestItem>> suggest(String keyword) async {
    final j = await _get('/aweme/v1/web/search/sug/', {'keyword': keyword});
    return _l(j['data']).map((e) => SuggestItem.fromJson(_m(e))).toList();
  }

  @override
  Future<List<HotBoardItem>> hotBoard() async {
    final j = await _get('/aweme/v1/web/hot/search/list/', {'detail_list': 1});
    final words = _l(_m(j['data'])['word_list']);
    var rank = 0;
    return words.map((e) {
      final m = _m(e);
      rank++;
      return HotBoardItem(
        rank: rank,
        word: '${m['word'] ?? ''}',
        heat: (m['hot_value'] as num?)?.toInt() ?? 0,
        tag: m['label'] == 1
            ? '新'
            : (m['label'] == 2 ? '热' : (m['label'] == 3 ? '爆' : null)),
      );
    }).toList();
  }

  @override
  Future<PageResult<VideoItem>> searchVideos(String keyword,
      {String? cursor}) async {
    final j = await _get('/aweme/v1/web/search/item/', {
      'keyword': keyword,
      'search_channel': 'aweme_general',
      'offset': cursor ?? 0,
      'count': 20,
      'query_correct_type': 1,
      'is_filter_search': 0,
    });
    final items = _l(j['data'])
        .map((e) => _m(_m(e)['aweme_info']))
        .where((e) => e.isNotEmpty)
        .map(Raw.video)
        .toList();
    return PageResult(
      items: items,
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<User>> searchUsers(String keyword, {String? cursor}) async {
    final j = await _get('/aweme/v1/web/discover/search/', {
      'keyword': keyword,
      'search_channel': 'aweme_user_web',
      'offset': cursor ?? 0,
      'count': 20,
      'type': 1,
    });
    return PageResult(
      items: _l(j['user_list'])
          .map((e) => Raw.user(_m(_m(e)['user_info'])))
          .toList(),
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<User> me() async {
    final j = await _get('/aweme/v1/web/user/profile/self/', {});
    final u = j['user'];
    if (u == null) throw DouyinException('没拿到自己的资料');
    return Raw.user(u);
  }

  @override
  Future<User> userProfile(String uid) async {
    final j = await _get('/aweme/v1/web/user/profile/other/', {
      'sec_user_id': uid,
      'publish_video_strategy_type': 2,
    });
    return Raw.user(j['user']);
  }

  @override
  Future<PageResult<VideoItem>> userVideos(
    String uid, {
    UserFeedTab tab = UserFeedTab.post,
    String? cursor,
  }) async {
    final path = switch (tab) {
      UserFeedTab.post => '/aweme/v1/web/aweme/post/',
      UserFeedTab.liked => '/aweme/v1/web/aweme/favorite/',
      UserFeedTab.collect => '/aweme/v1/web/aweme/collect/list/',
      UserFeedTab.private => '/aweme/v1/web/aweme/post/',
    };
    final j = await _get(
        path, {'sec_user_id': uid, 'max_cursor': cursor ?? 0, 'count': 20});
    return _videos(j, 'max_cursor');
  }

  @override
  Future<PageResult<VideoItem>> collectVideos({String? cursor}) async {
    final meUser = await me();
    return userVideos(meUser.secUid, tab: UserFeedTab.collect, cursor: cursor);
  }

  /// 关注列表：抖音 Web 端 `/aweme/v1/web/user/following/list/`
  @override
  Future<PageResult<User>> following(String uid, {String? cursor}) async {
    final j = await _get('/aweme/v1/web/user/following/list/', {
      'sec_user_id': uid,
      'max_time': cursor ?? '',
      'count': 20,
      'offset': 0,
      'source_type': 4,
    });
    return _userPage(j, 'followings');
  }

  /// 粉丝列表：`/aweme/v1/web/user/follower/list/`
  @override
  Future<PageResult<User>> followers(String uid, {String? cursor}) async {
    final j = await _get('/aweme/v1/web/user/follower/list/', {
      'sec_user_id': uid,
      'max_time': cursor ?? '',
      'count': 20,
      'offset': 0,
      'source_type': 4,
    });
    return _userPage(j, 'followers');
  }

  PageResult<User> _userPage(Map<String, dynamic> j, String key) {
    final raw = _l(j[key]).isEmpty ? _l(j['data']) : _l(j[key]);
    final items = raw
        .map((e) => Raw.user((e is Map ? e['user'] : null) ?? e))
        .where((u) => u.uid.isNotEmpty)
        .toList();
    final more = j['has_more'] == 1 || j['has_more'] == true;
    return PageResult(
      items: items,
      cursor: more ? j['max_time']?.toString() : null,
      hasMore: more,
    );
  }

  @override
  Future<PageResult<Conversation>> conversations({String? cursor}) async {
    // 未实测：Web 端会话列表可能改名或要求完整参数，404 时带全套参数再试一次
    const path = '/aweme/v1/web/im/conversation/list/';
    final params = <String, dynamic>{
      'cursor': cursor ?? 0,
      'count': 20,
      'source': 'web',
      'with_folded': 1,
      'with_total': 1,
    };
    Map<String, dynamic> j;
    try {
      j = await _get(path, params);
    } on DouyinAuthException {
      rethrow;
    } on DouyinException {
      // 再试一次同样路径，参数换成最简形态，排除参数不兼容
      j = await _get(path, {'cursor': cursor ?? 0, 'count': 20});
    }
    return PageResult(
      items: _l(j['conversations']).map(Raw.conversation).toList(),
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<MessageItem>> messages(String sessionId,
      {String? cursor}) async {
    final j = await _get('/aweme/v1/web/im/message/list/', {
      'conversation_id': sessionId,
      'cursor': cursor ?? 0,
      'count': 20,
    });
    return PageResult(
      items: _l(j['messages'])
          .map((e) => Raw.message(e, sessionId: sessionId))
          .toList(),
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<MessageItem> sendMessage(String sessionId, String text) async {
    await _get('/aweme/v1/web/im/message/send/', {
      'conversation_id': sessionId,
      'content': text,
      'message_type': 7,
    });
    return MessageItem(
      id: 'local_${DateTime.now().microsecondsSinceEpoch}',
      sessionId: sessionId,
      fromMe: true,
      text: text,
      time: DateTime.now(),
    );
  }

  @override
  Future<List<NotificationItem>> notifications({NoticeType? type}) async {
    final j = await _get('/aweme/v1/web/notice/list/', {});
    final items = _l(j['notice_list']).map(Raw.notice).toList();
    return type == null ? items : items.where((e) => e.type == type).toList();
  }

  /// 取某个直播间的 HLS 播放地址。
  ///
  /// Web 端两个入口都试：`/webcast/room/web/enter/` 和 `/webcast/room/enter/`。
  /// 流地址藏得比较深，三种形态都要认：
  /// 1. `stream_url.hls_pull_url_map`（map，直接取 FULL_HD1/HD1/SD1…）
  /// 2. `pull_data.stream_data`（**字符串里套 JSON**，要再 decode 一次）
  /// 3. 上面两种都没有时，从 `stream_url.pull_data` 里找 m3u8
  ///
  /// 拿不到就返回 null，绝不编一个地址出来。
  Future<String?> liveStreamUrl(String webRid) async {
    if (webRid.isEmpty) return null;
    const paths = ['/webcast/room/web/enter/', '/webcast/room/enter/'];
    for (final path in paths) {
      try {
        final j = await _get(path, {
          'web_rid': webRid,
          'aid': 6383,
          'device_platform': 'web',
          'browser_language': 'zh-CN',
          'browser_platform': 'Win32',
          'browser_name': 'Chrome',
          'browser_version': '131.0.0.0',
        });
        final url = _pickHlsFromRoom(j);
        if (url != null) return url;
      } catch (_) {
        // 换下一个入口
      }
    }
    return null;
  }

  /// 从任意一层的房间数据里捞出 m3u8
  String? _pickHlsFromRoom(Map<String, dynamic> j) {
    final room = _roomNode(j);
    if (room.isEmpty) return null;

    // 1) hls_pull_url_map
    final hlsMap = _m(_m(room['stream_url'])['hls_pull_url_map']);
    for (final key in ['FULL_HD1', 'HD1', 'SD1', 'SD2', 'ORIGIN']) {
      final v = hlsMap[key];
      if (v is String && v.contains('.m3u8')) return v;
    }
    for (final v in hlsMap.values) {
      if (v is String && v.contains('.m3u8')) return v;
    }

    // 2) pull_data.stream_data —— 字符串里是 JSON
    final pullData = room['pull_data'];
    final rawStream = pullData is Map ? pullData['stream_data'] : null;
    if (rawStream is String && rawStream.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawStream);
        final url = _hlsFromQualities(decoded);
        if (url != null) return url;
      } catch (_) {
        // 不是 JSON 就跳过
      }
    }

    // 3) stream_url.pull_data 里直接给
    final pull = _m(room['stream_url'])['pull_data'];
    if (pull is String && pull.contains('.m3u8')) {
      final match = RegExp(r'https?://[^"\s]+?\.m3u8[^"\s]*').firstMatch(pull);
      if (match != null) return _normalize(match.group(0)!);
    }

    return null;
  }

  Map<String, dynamic> _roomNode(Map<String, dynamic> j) {
    final data = j['data'];
    if (data is Map) {
      final inner = data['data'];
      if (inner is List && inner.isNotEmpty) return _m(inner.first);
      if (inner is Map) return _m(inner);
      if (data['room'] != null) return _m(data['room']);
      return _m(data);
    }
    if (data is List && data.isNotEmpty) return _m(data.first);
    return const {};
  }

  String? _hlsFromQualities(dynamic decoded) {
    if (decoded is! Map) return null;
    final data = decoded['data'];
    final qualities = data is Map ? data['qualities'] : null;
    if (qualities is! List) return null;
    // 画质从高到低
    const order = ['origin', 'uhd', 'hd', 'sd', 'ld'];
    for (final key in order) {
      for (final q in qualities) {
        final item = _m(q);
        if ('${item['name'] ?? item['quality'] ?? ''}'.toLowerCase() != key) {
          continue;
        }
        final info = _m(item['stream_info']);
        final main = info['main'];
        if (main is Map) {
          final hls = main['hls'];
          if (hls is String && hls.isNotEmpty) return _normalize(hls);
        }
      }
    }
    // 没对上名字就退第一个有 hls 的
    for (final q in qualities) {
      final main = _m(_m(q)['stream_info'])['main'];
      if (main is Map) {
        final hls = main['hls'];
        if (hls is String && hls.isNotEmpty) return _normalize(hls);
      }
    }
    return null;
  }

  String _normalize(String url) => url.startsWith('//') ? 'https:$url' : url;

  @override
  Future<List<LiveRoom>> liveFeed({int count = 10}) async {
    final j = await _get('/webcast/feed/', {
      'count': count,
      'channel': 'web',
      'type': 1,
      'is_draw': 1,
      'live_id': 1,
    });
    return _l(j['data']).map((e) {
      final m = _m(e);
      final owner = _m(m['owner']);
      final stream = _m(m['stream_url']);
      final hls = _m(stream['hls_pull_url_map']);
      final flv = _m(stream['flv_pull_url']);
      return LiveRoom(
        id: '${m['id_str'] ?? m['id'] ?? ''}',
        title: '${m['title'] ?? ''}',
        cover: Raw.firstUrl(_m(m['cover'])['url_list']),
        nickname: '${owner['nickname'] ?? ''}',
        avatar: Raw.firstUrl(_m(owner['avatar_thumb'])['url_list']),
        online: (_m(m['stats'])['total_user'] as num?)?.toInt() ?? 0,
        hlsUrl: hls['FULL_HD1']?.toString() ?? hls['HD1']?.toString(),
        flvUrl: flv['FULL_HD1']?.toString() ?? flv['HD1']?.toString(),
      );
    }).toList();
  }

  @override
  Future<VideoItem> publish({
    required String localPath,
    required String caption,
    required List<String> tags,
    String? musicTitle,
    bool isPrivate = false,
  }) async {
    throw DouyinException('App 内暂不支持上传，见 docs/OPENAPI.md');
  }
}

class DouyinException implements Exception {
  DouyinException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// 登录态失效（status_code=8）。
/// 上层拿到它就应该引导用户重新登录，而不是当成普通网络错误。
class DouyinAuthException extends DouyinException {
  DouyinAuthException([String? message]) : super(message ?? '登录态失效，请重新登录');
  bool get needLogin => true;
}

/// 抖音的 status_code 转人话。
/// 只有 0 是成功；8 = 未登录；2483 = 搜索需要登录；其余带原码方便排查。
Never throwStatusCode(int code, String? msg, String path) {
  final detail = (msg == null || msg.trim().isEmpty) ? '' : '：$msg';
  if (code == 8) {
    throw DouyinAuthException('登录态失效，请重新登录（$path）');
  }
  if (code == 2483) {
    throw DouyinException('需要登录后才能搜索（2483）');
  }
  throw DouyinException('抖音返回 status_code=$code$detail（$path）');
}
