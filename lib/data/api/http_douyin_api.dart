import 'package:dio/dio.dart';

import '../../core/constants.dart';
import '../../core/env.dart';
import '../models/comment.dart';
import '../models/message.dart';
import '../models/paged.dart';
import '../models/search.dart';
import '../models/user.dart';
import '../models/video.dart';
import 'douyin_api.dart';
import 'signer.dart';

/// 真实接口实现。
///
/// 只做「协议搬运」：路径、参数名、响应字段映射都集中在这里，
/// 抖音改字段时只动这一个文件。签名交给 [Signer]。
class HttpDouyinApi extends DouyinApi {
  final Signer signer;
  final Dio _dio;
  final Map<String, String> cookies;

  HttpDouyinApi({required this.signer, Map<String, String> cookies = const {}})
      : cookies = Map.of(cookies),
        _dio = Dio(
          BaseOptions(
            baseUrl: 'https://www.douyin.com',
            connectTimeout: Env.connectTimeout,
            receiveTimeout: Env.receiveTimeout,
            headers: {'User-Agent': Env.mobileUa},
          ),
        );

  // ================= 底层 =================

  Future<Map<String, dynamic>> _get(
    String path,
    Map<String, dynamic> query,
  ) async {
    final signed = await signer.sign(path, query);
    final res = await _dio.get<dynamic>(
      signed.path,
      queryParameters: signed.query,
      options: Options(headers: {...signed.headers, 'Cookie': _cookieHeader()}),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      final code = data['status_code'];
      if (code != null && code != 0) {
        throw DouyinApiException('接口返回异常 status_code=$code');
      }
      return data;
    }
    throw DouyinApiException('响应格式不认识: ${data.runtimeType}');
  }

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body,
  ) async {
    final signed = await signer.sign(path, body);
    final res = await _dio.post<dynamic>(
      signed.path,
      queryParameters: signed.query,
      options: Options(headers: {...signed.headers, 'Cookie': _cookieHeader()}),
    );
    final data = res.data;
    if (data is Map<String, dynamic>) {
      final code = data['status_code'];
      if (code != null && code != 0) {
        throw DouyinApiException('接口返回异常 status_code=$code');
      }
      return data;
    }
    throw DouyinApiException('响应格式不认识');
  }

  String _cookieHeader() =>
      cookies.entries.map((e) => '${e.key}=${e.value}').join('; ');

  static Map<String, dynamic> _asMap(dynamic v) =>
      (v as Map?)?.cast<String, dynamic>() ?? const {};

  static List<Map<String, dynamic>> _listOf(dynamic v) =>
      (v as List?)?.map((e) => _asMap(e)).toList() ?? const [];

  // ================= 信息流 =================

  @override
  Future<PageResult<VideoItem>> feed({
    required FeedType type,
    String? cursor,
    int count = Const.pageSize,
  }) async {
    final String path;
    final String cursorKey;
    final String firstCursor;
    final query = <String, dynamic>{'count': count};

    switch (type) {
      case FeedType.recommend:
        path = '/aweme/v1/web/tab/feed/';
        cursorKey = 'max_cursor';
        firstCursor = '0';
        query.addAll({
          'refresh_index': cursor == null ? 1 : 2,
          'tag_id': '',
          'refer_id': '',
          'gps_access': 0,
          'address_book_access': 0,
        });
      case FeedType.following:
        path = '/aweme/v1/web/feed/follow/';
        cursorKey = 'max_cursor';
        firstCursor = '0';
        query.addAll({'min_cursor': 0, 'pull_type': 1});
      case FeedType.friends:
        path = '/aweme/v1/web/familiar/feed/';
        cursorKey = 'cursor';
        firstCursor = '0';
    }

    query[cursorKey] = cursor ?? firstCursor;
    final j = await _get(path, query);
    final list = _listOf(j['aweme_list']).map(VideoItem.fromJson).toList();
    return PageResult(
      items: list,
      cursor: j[cursorKey]?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<VideoItem> videoDetail(String awemeId) async {
    final j = await _get('/aweme/v1/web/aweme/detail/', {'aweme_id': awemeId});
    return VideoItem.fromJson(_asMap(j['aweme_detail']));
  }

  // ================= 互动 =================

  @override
  Future<VideoItem> likeVideo(String awemeId, bool like) async {
    await _post('/aweme/v1/web/commit/item/digg/', {
      'aweme_id': awemeId,
      'type': like ? 1 : 0,
    });
    return videoDetail(awemeId);
  }

  @override
  Future<VideoItem> collectVideo(String awemeId, bool collect) async {
    await _post('/aweme/v1/web/aweme/collect/', {
      'aweme_id': awemeId,
      'action': collect ? 1 : 0,
    });
    return videoDetail(awemeId);
  }

  @override
  Future<Comment> likeComment(String commentId, bool like) async {
    final j = await _post('/aweme/v1/web/comment/digg/', {
      'cid': commentId,
      'aweme_id': '',
      'type': like ? 1 : 0,
    });
    return Comment.fromJson(_asMap(j['comment']));
  }

  @override
  Future<User> followUser(String uid, bool follow) async {
    await _post('/aweme/v1/web/commit/follow/user/', {
      'user_id': uid,
      'type': follow ? 1 : 0,
    });
    return userProfile(uid);
  }

  @override
  Future<void> report(String targetId, String reason) async {
    await _post('/aweme/v1/web/commit/report/', {
      'object_id': targetId,
      'reason': reason,
    });
  }

  @override
  Future<void> notInterested(String awemeId) async {
    await _post('/aweme/v1/web/commit/item/dislike/', {'aweme_id': awemeId});
  }

  // ================= 评论 =================

  @override
  Future<PageResult<Comment>> comments(String awemeId, {String? cursor}) async {
    final j = await _get('/aweme/v1/web/comment/list/', {
      'aweme_id': awemeId,
      'cursor': cursor ?? 0,
      'count': 20,
      'item_type': 0,
    });
    final list = _listOf(j['comments']).map(Comment.fromJson).toList();
    return PageResult(
      items: list,
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<Comment>> replies(
    String awemeId,
    String commentId, {
    String? cursor,
  }) async {
    final j = await _get('/aweme/v1/web/comment/list/reply/', {
      'item_id': awemeId,
      'comment_id': commentId,
      'cursor': cursor ?? 0,
      'count': 20,
    });
    final list = _listOf(j['comments']).map(Comment.fromJson).toList();
    return PageResult(
      items: list,
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<Comment> postComment(
    String awemeId,
    String text, {
    String? replyToCid,
  }) async {
    final j = await _post('/aweme/v1/web/comment/publish/', {
      'aweme_id': awemeId,
      'text': text,
      if (replyToCid != null) 'reply_id': replyToCid,
      'text_extra': '[]',
    });
    return Comment.fromJson(_asMap(j['comment']));
  }

  @override
  Future<void> deleteComment(String awemeId, String cid) async {
    await _post('/aweme/v1/web/comment/delete/', {
      'aweme_id': awemeId,
      'cid': cid,
    });
  }

  // ================= 搜索 =================

  @override
  Future<List<SuggestItem>> suggest(String keyword) async {
    final j = await _get('/aweme/v1/web/search/sug/', {'keyword': keyword});
    return (j['data'] as List? ?? const [])
        .map((e) => SuggestItem.fromJson(_asMap(e)))
        .toList();
  }

  @override
  Future<List<HotBoardItem>> hotBoard() async {
    final j = await _get('/aweme/v1/web/hot/search/list/', {'detail_list': 1});
    final words = _asMap(j['data'])['word_list'] as List? ?? const [];
    var rank = 0;
    return words.map((e) {
      final m = _asMap(e);
      rank++;
      return HotBoardItem(
        rank: rank,
        word: '${m['word'] ?? ''}',
        heat: (m['hot_value'] as num?)?.toInt() ?? 0,
        tag: (m['label'] as num?) == 1
            ? '新'
            : ((m['label'] as num?) == 2 ? '热' : null),
      );
    }).toList();
  }

  @override
  Future<PageResult<VideoItem>> searchVideos(
    String keyword, {
    String? cursor,
  }) async {
    final j = await _get('/aweme/v1/web/search/item/', {
      'keyword': keyword,
      'search_channel': 'aweme_general',
      'offset': cursor ?? 0,
      'count': 20,
      'query_correct_type': 1,
      'is_filter_search': 0,
    });
    final list = _listOf(j['data'])
        .map((e) => _asMap(e['aweme_info']))
        .where((e) => e.isNotEmpty)
        .map(VideoItem.fromJson)
        .toList();
    return PageResult(
      items: list,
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
    final list = _listOf(j['user_list'])
        .map((e) => User.fromJson(_asMap(e['user_info'])))
        .toList();
    return PageResult(
      items: list,
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  // ================= 用户 =================

  @override
  Future<User> me() async {
    final j = await _get('/aweme/v1/web/im/user/info/', {});
    return User.fromJson(_asMap(j['user']));
  }

  @override
  Future<User> userProfile(String uid) async {
    final j = await _get('/aweme/v1/web/user/profile/other/', {
      'sec_user_id': uid,
      'publish_video_strategy_type': 2,
    });
    return User.fromJson(_asMap(j['user']));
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
    final j = await _get(path, {
      'sec_user_id': uid,
      'max_cursor': cursor ?? 0,
      'count': 20,
    });
    final list = _listOf(j['aweme_list']).map(VideoItem.fromJson).toList();
    return PageResult(
      items: list,
      cursor: j['max_cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  // ================= 消息 =================

  @override
  Future<PageResult<Conversation>> conversations({String? cursor}) async {
    final j = await _get('/aweme/v1/web/im/conversation/list/', {
      'cursor': cursor ?? 0,
      'count': 20,
    });
    final list =
        _listOf(j['conversations']).map(Conversation.fromJson).toList();
    return PageResult(
      items: list,
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<MessageItem>> messages(
    String sessionId, {
    String? cursor,
  }) async {
    final j = await _get('/aweme/v1/web/im/message/list/', {
      'conversation_id': sessionId,
      'cursor': cursor ?? 0,
      'count': 20,
    });
    final list = _listOf(j['messages']).map(MessageItem.fromJson).toList();
    return PageResult(
      items: list,
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<MessageItem> sendMessage(String sessionId, String text) async {
    final j = await _post('/aweme/v1/web/im/message/send/', {
      'conversation_id': sessionId,
      'content': text,
      'message_type': 7,
    });
    return MessageItem.fromJson(_asMap(j['message']));
  }

  @override
  Future<List<NotificationItem>> notifications({NoticeType? type}) async {
    final j = await _get('/aweme/v1/web/notice/list/', {
      if (type != null) 'notice_type': type.name,
    });
    return _listOf(j['notice_list']).map(NotificationItem.fromJson).toList();
  }

  // ================= 发布 =================

  @override
  Future<VideoItem> publish({
    required String localPath,
    required String caption,
    required List<String> tags,
    String? musicTitle,
    bool isPrivate = false,
  }) async {
    // 1) 取上传凭证 2) 分片上传 3) 提交审核
    final ticket = await _get('/aweme/v1/web/video/upload/auth/', {
      'video_id': '',
    });
    final auth = _asMap(ticket['auth']);
    await _dio.post<dynamic>(
      'https://tos-d-x-hl.bytedance.com/upload/v1/${auth['service_id'] ?? ''}',
      data: {'file': localPath},
      options: Options(headers: {'Authorization': '${auth['token'] ?? ''}'}),
    );
    final j = await _post('/aweme/v1/web/aweme/create/', {
      'text': caption,
      'text_extra': tags.map((t) => {'hashtag_name': t, 'type': 1}).toList(),
      'video_id': '${auth['video_id'] ?? ''}',
      'private_setting': isPrivate ? 1 : 0,
    });
    return VideoItem.fromJson(_asMap(j['aweme']));
  }
}

class DouyinApiException implements Exception {
  final String message;
  DouyinApiException(this.message);
  @override
  String toString() => message;
}
