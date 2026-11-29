import '../../core/constants.dart';
import '../models/comment.dart';
import '../models/live.dart';
import '../models/message.dart';
import '../models/paged.dart';
import '../models/search.dart';
import '../models/user.dart';
import '../models/video.dart';
import 'douyin_api.dart';
import 'douyin_raw.dart';
import 'web_engine.dart';

/// 用 App 内置 WebEngine 取数据，不依赖任何外部程序。
class WebviewDouyinApi extends DouyinApi {
  WebviewDouyinApi({WebEngine? engine}) : _e = engine ?? WebEngine.instance;

  final WebEngine _e;

  static List<dynamic> _l(dynamic v) => (v as List?) ?? const [];
  static Map<String, dynamic> _m(dynamic v) =>
      (v as Map?)?.cast<String, dynamic>() ?? const {};

  PageResult<VideoItem> _videos(Map<String, dynamic> j, String cursorKey) {
    final list = _l(j['aweme_list']).map(Raw.video).toList();
    return PageResult(
      items: list,
      cursor: j[cursorKey]?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<VideoItem>> feed({
    required FeedType type,
    String? cursor,
    int count = 10,
  }) async {
    if (type == FeedType.following) {
      final j = await _e.get('/aweme/v1/web/feed/follow/', {
        'count': count,
        'max_cursor': cursor ?? 0,
        'min_cursor': 0,
        'pull_type': 1,
      });
      return _videos(j, 'max_cursor');
    }
    final j = await _e.get('/aweme/v1/web/tab/feed/', {
      'count': count,
      'refresh_index': cursor == null ? 1 : 2,
      'tag_id': '',
      'refer_id': '',
      'gps_access': 0,
      'address_book_access': 0,
    });
    return _videos(j, 'max_cursor');
  }

  @override
  Future<VideoItem> videoDetail(String awemeId) async {
    final j =
        await _e.get('/aweme/v1/web/aweme/detail/', {'aweme_id': awemeId});
    return Raw.video(j['aweme_detail']);
  }

  @override
  Future<VideoItem> likeVideo(String awemeId, bool like) async {
    await _e.get('/aweme/v1/web/commit/item/digg/', {
      'aweme_id': awemeId,
      'type': like ? 1 : 0,
    });
    return videoDetail(awemeId);
  }

  @override
  Future<VideoItem> collectVideo(String awemeId, bool collect) async {
    await _e.get('/aweme/v1/web/aweme/collect/', {
      'aweme_id': awemeId,
      'action': collect ? 1 : 0,
    });
    return videoDetail(awemeId);
  }

  @override
  Future<Comment> likeComment(String commentId, bool like) async {
    await _e.get('/aweme/v1/web/comment/digg/', {
      'cid': commentId,
      'type': like ? 1 : 0,
    });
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
    await _e.get('/aweme/v1/web/commit/follow/user/', {
      'user_id': uid,
      'sec_user_id': uid,
      'type': follow ? 1 : 0,
    });
    return userProfile(uid);
  }

  @override
  Future<void> report(String targetId, String reason) async {
    await _e.get('/aweme/v1/web/commit/report/',
        {'object_id': targetId, 'reason': reason});
  }

  @override
  Future<void> notInterested(String awemeId) async {
    await _e.get('/aweme/v1/web/commit/item/dislike/', {'aweme_id': awemeId});
  }

  @override
  Future<PageResult<Comment>> comments(String awemeId, {String? cursor}) async {
    final j = await _e.get('/aweme/v1/web/comment/list/', {
      'aweme_id': awemeId,
      'cursor': cursor ?? 0,
      'count': 20,
      'item_type': 0,
    });
    return PageResult(
      items: _l(j['comments']).map(Raw.comment).toList(),
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<Comment>> replies(String awemeId, String commentId,
      {String? cursor}) async {
    final j = await _e.get('/aweme/v1/web/comment/list/reply/', {
      'item_id': awemeId,
      'comment_id': commentId,
      'cursor': cursor ?? 0,
      'count': 20,
    });
    return PageResult(
      items: _l(j['comments']).map(Raw.comment).toList(),
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<Comment> postComment(String awemeId, String text,
      {String? replyToCid}) async {
    final j = await _e.get('/aweme/v1/web/comment/publish/', {
      'aweme_id': awemeId,
      'text': text,
      'reply_id': replyToCid ?? '',
      'text_extra': '[]',
    });
    final c = j['comment'];
    if (c == null) throw Exception('评论没发出去');
    return Raw.comment(c);
  }

  @override
  Future<void> deleteComment(String awemeId, String cid) async {
    await _e.get(
        '/aweme/v1/web/comment/delete/', {'aweme_id': awemeId, 'cid': cid});
  }

  @override
  Future<List<SuggestItem>> suggest(String keyword) async {
    final j = await _e.get('/aweme/v1/web/search/sug/', {'keyword': keyword});
    return _l(j['data']).map((e) => SuggestItem.fromJson(_m(e))).toList();
  }

  @override
  Future<List<HotBoardItem>> hotBoard() async {
    final j =
        await _e.get('/aweme/v1/web/hot/search/list/', {'detail_list': 1});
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
    final j = await _e.get('/aweme/v1/web/search/item/', {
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
    final j = await _e.get('/aweme/v1/web/discover/search/', {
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
    final j = await _e.get('/aweme/v1/web/im/user/info/', {});
    return Raw.user(j['user']);
  }

  @override
  Future<User> userProfile(String uid) async {
    final j = await _e.get('/aweme/v1/web/user/profile/other/', {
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
    final j = await _e.get(path, {
      'sec_user_id': uid,
      'max_cursor': cursor ?? 0,
      'count': 20,
    });
    return _videos(j, 'max_cursor');
  }

  @override
  Future<PageResult<Conversation>> conversations({String? cursor}) async {
    final j = await _e.get('/aweme/v1/web/im/conversation/list/', {
      'cursor': cursor ?? 0,
      'count': 20,
    });
    return PageResult(
      items: _l(j['conversations']).map(Raw.conversation).toList(),
      cursor: j['cursor']?.toString(),
      hasMore: j['has_more'] == 1,
    );
  }

  @override
  Future<PageResult<MessageItem>> messages(String sessionId,
      {String? cursor}) async {
    final j = await _e.get('/aweme/v1/web/im/message/list/', {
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
    await _e.get('/aweme/v1/web/im/message/send/', {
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
    final j = await _e.get('/aweme/v1/web/notice/list/', {});
    final items = _l(j['notice_list']).map(Raw.notice).toList();
    return type == null ? items : items.where((e) => e.type == type).toList();
  }

  @override
  Future<PageResult<VideoItem>> collectVideos({String? cursor}) async {
    final meUser = await me();
    final j = await _e.get('/aweme/v1/web/aweme/collect/list/', {
      'sec_user_id': meUser.secUid,
      'max_cursor': cursor ?? 0,
      'count': 20,
    });
    return _videos(j, 'max_cursor');
  }

  @override
  Future<List<LiveRoom>> liveFeed({int count = 10}) async {
    final j = await _e.get('/webcast/feed/', {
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
    throw Exception('App 内直传走开放平台，见 docs/OPENAPI.md');
  }
}
