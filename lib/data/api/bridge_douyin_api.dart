import 'dart:io';

import 'package:dio/dio.dart';

import '../../core/constants.dart';
import '../models/comment.dart';
import '../models/message.dart';
import '../models/paged.dart';
import '../models/live.dart';
import '../models/search.dart';
import '../models/user.dart';
import '../models/video.dart';
import 'douyin_api.dart';
import 'douyin_raw.dart';

/// bridge 模式：请求本机/局域网里的 `tools/douyin-bridge`（见该目录 README）。
/// 签名、cookie、风控都在桥那边解决，客户端只管拿 JSON。
class BridgeDouyinApi extends DouyinApi {
  BridgeDouyinApi({required this.baseUrl, Dio? dio})
      : _dio = dio ??
            Dio(BaseOptions(
              baseUrl: baseUrl,
              connectTimeout: const Duration(seconds: 12),
              receiveTimeout: const Duration(seconds: 25),
            ));

  final String baseUrl;
  final Dio _dio;

  Future<dynamic> _get(String path, [Map<String, dynamic>? q]) async {
    final res = await _dio.get<dynamic>(path, queryParameters: q);
    return _unwrap(res.data);
  }

  Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    final res = await _dio.post<dynamic>(path, data: body);
    return _unwrap(res.data);
  }

  dynamic _unwrap(dynamic data) {
    if (data is Map) {
      final code = data['status_code'];
      if (code != null && code != 0) {
        throw BridgeException('${data['error'] ?? '桥接返回异常 code=$code'}');
      }
      return data['data'];
    }
    return data;
  }

  static Map<String, dynamic> _m(dynamic v) =>
      (v as Map?)?.cast<String, dynamic>() ?? const {};

  static List<dynamic> _l(dynamic v) => (v as List?) ?? const [];

  @override
  Future<PageResult<VideoItem>> feed({
    required FeedType type,
    String? cursor,
    int count = 10,
  }) async {
    final path = type == FeedType.following ? '/following' : '/feed';
    final data = _m(await _get(path, {'count': count, 'cursor': cursor}));
    return PageResult(
      items: _l(data['list']).map(Raw.video).toList(),
      cursor: data['cursor']?.toString(),
      hasMore: data['has_more'] == 1 || data['has_more'] == true,
    );
  }

  @override
  Future<VideoItem> videoDetail(String awemeId) async {
    final data = _m(await _get('/detail', {'aweme_id': awemeId}));
    return Raw.video(data['detail']);
  }

  @override
  Future<VideoItem> likeVideo(String awemeId, bool like) async {
    await _post('/like', {'aweme_id': awemeId, 'like': like});
    return videoDetail(awemeId);
  }

  @override
  Future<VideoItem> collectVideo(String awemeId, bool collect) async {
    await _post('/collect', {'aweme_id': awemeId, 'collect': collect});
    return videoDetail(awemeId);
  }

  @override
  Future<Comment> likeComment(String commentId, bool like) async {
    await _post('/like_comment', {'cid': commentId, 'like': like});
    // 抖音这个接口不回评论体，返回占位；调用方不做替换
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
    await _post('/follow', {'uid': uid, 'sec_uid': uid, 'follow': follow});
    return userProfile(uid);
  }

  @override
  Future<void> report(String targetId, String reason) async {
    await _post('/report', {'object_id': targetId, 'reason': reason});
  }

  @override
  Future<void> notInterested(String awemeId) async {
    await _post('/dislike', {'aweme_id': awemeId});
  }

  @override
  Future<PageResult<Comment>> comments(String awemeId, {String? cursor}) async {
    final data =
        _m(await _get('/comments', {'aweme_id': awemeId, 'cursor': cursor}));
    return PageResult(
      items: _l(data['list']).map(Raw.comment).toList(),
      cursor: data['cursor']?.toString(),
      hasMore: data['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<Comment>> replies(
    String awemeId,
    String commentId, {
    String? cursor,
  }) async {
    final data = _m(await _get('/replies', {
      'aweme_id': awemeId,
      'comment_id': commentId,
      'cursor': cursor,
    }));
    return PageResult(
      items: _l(data['list']).map(Raw.comment).toList(),
      cursor: data['cursor']?.toString(),
      hasMore: data['has_more'] == 1,
    );
  }

  @override
  Future<Comment> postComment(String awemeId, String text,
      {String? replyToCid}) async {
    final data = await _post('/comment', {
      'aweme_id': awemeId,
      'text': text,
      'reply_id': replyToCid,
    });
    final c = _m(data)['comment'];
    if (c == null) throw const BridgeException('评论已提交但未返回内容');
    return Raw.comment(c);
  }

  @override
  Future<void> deleteComment(String awemeId, String cid) async {
    await _post('/comment/delete', {'aweme_id': awemeId, 'cid': cid});
  }

  @override
  Future<List<SuggestItem>> suggest(String keyword) async {
    final list = _l(await _get('/suggest', {'keyword': keyword}));
    return list
        .map((e) => SuggestItem.fromJson(_m(e)))
        .where((e) => e.word.isNotEmpty)
        .toList();
  }

  @override
  Future<List<HotBoardItem>> hotBoard() async {
    final list = _l(await _get('/hot'));
    return list
        .map((e) => HotBoardItem(
              rank: (_m(e)['rank'] as num?)?.toInt() ?? 0,
              word: '${_m(e)['word'] ?? ''}',
              heat: (_m(e)['heat'] as num?)?.toInt() ?? 0,
              tag: _m(e)['tag']?.toString(),
            ))
        .toList();
  }

  @override
  Future<PageResult<VideoItem>> searchVideos(String keyword,
      {String? cursor}) async {
    final data = _m(await _get('/search', {
      'keyword': keyword,
      'type': 'video',
      'cursor': cursor,
    }));
    final items = _l(data['list'])
        .map((e) => _m(e)['aweme_info'] ?? e)
        .map(Raw.video)
        .toList();
    return PageResult(
      items: items,
      cursor: data['cursor']?.toString(),
      hasMore: data['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<User>> searchUsers(String keyword, {String? cursor}) async {
    final data = _m(await _get('/search', {
      'keyword': keyword,
      'type': 'user',
      'cursor': cursor,
    }));
    final items =
        _l(data['list']).map((e) => Raw.user(_m(e)['user_info'] ?? e)).toList();
    return PageResult(
      items: items,
      cursor: data['cursor']?.toString(),
      hasMore: data['has_more'] == 1,
    );
  }

  @override
  Future<User> me() async => Raw.user(await _get('/me'));

  @override
  Future<User> userProfile(String uid) async =>
      Raw.user(await _get('/user', {'sec_uid': uid}));

  @override
  Future<PageResult<VideoItem>> userVideos(
    String uid, {
    UserFeedTab tab = UserFeedTab.post,
    String? cursor,
  }) async {
    final data = _m(await _get('/user/videos', {
      'sec_uid': uid,
      'tab': tab.name,
      'cursor': cursor,
    }));
    return PageResult(
      items: _l(data['list']).map(Raw.video).toList(),
      cursor: data['cursor']?.toString(),
      hasMore: data['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<Conversation>> conversations({String? cursor}) async {
    final data = _m(await _get('/conversations', {'cursor': cursor}));
    return PageResult(
      items: _l(data['list']).map(Raw.conversation).toList(),
      cursor: data['cursor']?.toString(),
      hasMore: data['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<MessageItem>> messages(String sessionId,
      {String? cursor}) async {
    final data = _m(await _get('/messages', {
      'session_id': sessionId,
      'cursor': cursor,
    }));
    return PageResult(
      items: _l(data['list'])
          .map((e) => Raw.message(e, sessionId: sessionId))
          .toList(),
      cursor: data['cursor']?.toString(),
      hasMore: data['has_more'] == 1,
    );
  }

  @override
  Future<MessageItem> sendMessage(String sessionId, String text) async {
    await _post('/message', {'session_id': sessionId, 'text': text});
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
    final list = _l(await _get('/notifications'));
    final items = list.map(Raw.notice).toList();
    return type == null ? items : items.where((e) => e.type == type).toList();
  }

  @override
  Future<PageResult<VideoItem>> collectVideos({String? cursor}) async {
    final meUser = await me();
    final data = _m(await _get('/user/videos', {
      'sec_uid': meUser.secUid,
      'tab': 'collect',
      'cursor': cursor,
    }));
    return PageResult(
      items: _l(data['list']).map(Raw.video).toList(),
      cursor: data['cursor']?.toString(),
      hasMore: data['has_more'] == 1,
    );
  }

  @override
  Future<List<LiveRoom>> liveFeed({int count = 10}) async {
    final list = _l(await _get('/live', {'count': count}));
    return list.map((e) {
      final j = _m(e);
      final owner = _m(j['owner']);
      final stream = _m(j['stream_url']);
      final hlsMap = _m(stream['hls_pull_url_map']);
      final flvMap = _m(stream['flv_pull_url']);
      return LiveRoom(
        id: '${j['id_str'] ?? j['id'] ?? ''}',
        title: '${j['title'] ?? ''}',
        cover: Raw.firstUrl(j['cover']?['url_list'] ??
            j['owner']?['avatar_thumb']?['url_list']),
        nickname: '${owner['nickname'] ?? ''}',
        avatar: Raw.firstUrl(owner['avatar_thumb']?['url_list']),
        online: (_m(j['stats'])['total_user'] as num?)?.toInt() ?? 0,
        hlsUrl: hlsMap['FULL_HD1']?.toString() ?? hlsMap['HD1']?.toString(),
        flvUrl: flvMap['FULL_HD1']?.toString() ?? flvMap['HD1']?.toString(),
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
    if (isPrivate || (musicTitle != null && musicTitle.isNotEmpty)) {
      throw const BridgeException('当前发布接口尚未确认支持隐私设置或指定音乐');
    }
    final file = File(localPath);
    if (!await file.exists()) {
      throw const BridgeException('本地文件不存在，重新选一次素材');
    }
    final bytes = await file.readAsBytes();
    final name = localPath.split('/').last;
    final text = [
      caption,
      if (tags.isNotEmpty) tags.map((t) => '#$t').join(' '),
    ].join(' ');

    try {
      final response = await _dio
          .post<dynamic>(
            '/dop/publish',
            queryParameters: {'text': text, 'private': isPrivate ? 1 : 0},
            data: bytes,
            options: Options(
              contentType: 'application/octet-stream',
              headers: {'x-file-name': name},
              sendTimeout: const Duration(minutes: 5),
              receiveTimeout: const Duration(minutes: 5),
            ),
          )
          .then((r) => r.data);
      final data = _m(_unwrap(response));
      final itemId = '${data['item_id'] ?? data['video_id'] ?? ''}';
      if (itemId.isEmpty) {
        throw const BridgeException('发布结果缺少作品编号，请到抖音核实后再操作');
      }
      return VideoItem(
        id: itemId,
        desc: caption,
        playUrl: localPath,
        cover: '',
        author: const User(uid: '', nickname: '我', avatar: ''),
        tags: tags,
        createTime: DateTime.now(),
      );
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? '${(e.response!.data as Map)['error'] ?? e.message}'
          : '${e.message}';
      throw BridgeException(
        msg.contains('还没授权') ? '还没在开放平台授权：先打开桥的 /dop/url 授权一次' : msg,
      );
    }
  }
}

class BridgeException implements Exception {
  const BridgeException(this.message);
  final String message;
  @override
  String toString() => message;
}
