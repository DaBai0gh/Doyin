import '../models/comment.dart';
import '../models/message.dart';
import '../models/user.dart';
import '../models/video.dart';

/// 抖音原始 JSON 到模型的映射。字段改动只动这里。
import 'dart:convert';

class Raw {
  Raw._();

  /// 有时接口返回 JSON 字符串，这里统一解析
  static Map<String, dynamic>? jsonOrNull(String text) {
    try {
      final v = jsonDecode(text);
      return v is Map ? v.cast<String, dynamic>() : null;
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> m(dynamic v) =>
      (v as Map?)?.cast<String, dynamic>() ?? const {};

  static List<dynamic> l(dynamic v) => (v as List?) ?? const [];

  static String firstUrl(dynamic urlList) {
    final list = l(urlList);
    if (list.isEmpty) return '';
    return '${list.first}'.replaceAll('playwm', 'play');
  }

  /// 视频地址：必须优先用 /aweme/v1/play/ 这种接口地址。
  /// douyinvod.com 的直链有时效签名，第三方请求一律 403。
  static String videoUrl(dynamic urlList) {
    final list = l(urlList).map((e) => '$e').toList();
    if (list.isEmpty) return '';
    final play = list.firstWhere(
      (u) => u.contains('/aweme/v1/play/'),
      orElse: () => '',
    );
    if (play.isNotEmpty) return play.replaceAll('playwm', 'play');
    // 没有 play 接口就退回直链（部分老视频只有直链）
    return list.first.replaceAll('playwm', 'play');
  }

  static User user(dynamic raw) {
    final j = m(raw);
    return User(
      uid: '${j['sec_uid'] ?? j['uid'] ?? ''}',
      secUid: '${j['sec_uid'] ?? ''}',
      nickname: '${j['nickname'] ?? ''}',
      avatar: firstUrl(
          j['avatar_thumb']?['url_list'] ?? j['avatar_larger']?['url_list']),
      signature: '${j['signature'] ?? ''}',
      followingCount: (j['following_count'] as num?)?.toInt() ?? 0,
      followerCount: (j['follower_count'] as num?)?.toInt() ?? 0,
      likeCount: (j['total_favorited'] as num?)?.toInt() ?? 0,
      awemeCount: (j['aweme_count'] as num?)?.toInt() ?? 0,
      isFollowing: j['following_status'] == 1,
      uniqueId: j['unique_id']?.toString(),
    );
  }

  /// 兜底：用 video_id 拼出可播放的接口地址
  static String playUrlFromUri(String uri) => Uri.https(
        'www.douyin.com',
        '/aweme/v1/play/',
        {'video_id': uri, 'ratio': '1080p', 'line': '0'},
      ).toString();

  static VideoItem video(dynamic raw) {
    final j = m(raw);
    final video = m(j['video']);
    final stats = m(j['statistics']);
    final address = m(video['play_addr']);
    final urls = l(address['url_list']);
    var play = videoUrl(urls);
    final uri = '${address['uri'] ?? ''}';
    // CDN 直链可能失效或拒绝来源；接口提供 video_id 时优先使用播放接口。
    if (uri.isNotEmpty && (play.isEmpty || !play.contains('/aweme/v1/play/'))) {
      play = playUrlFromUri(uri);
    }
    final cover = firstUrl(
      video['cover']?['url_list'] ??
          video['origin_cover']?['url_list'] ??
          video['dynamic_cover']?['url_list'],
    );
    final durationMs = (video['duration'] as num?)?.toInt() ?? 0;
    final tags = <String>[];
    for (final t in l(j['text_extra'])) {
      final name = m(t)['hashtag_name'];
      if (name != null && '$name'.isNotEmpty) tags.add('$name');
    }

    // 图文作品：images[] / image_post_info.images[] 里取图
    final imageList = <String>[];
    for (final raw in l(j['images'])) {
      final url = firstUrl(m(raw)['url_list']);
      if (url.isNotEmpty) imageList.add(url);
    }
    if (imageList.isEmpty) {
      for (final raw in l(m(j['image_post_info'])['images'])) {
        final item = m(raw);
        final url =
            firstUrl(m(item['display_image'])['url_list'] ?? item['url_list']);
        if (url.isNotEmpty && !imageList.contains(url)) imageList.add(url);
      }
    }

    return VideoItem(
      id: '${j['aweme_id'] ?? ''}',
      desc: '${j['desc'] ?? ''}',
      playUrl: play,
      cover: cover,
      durationSec: durationMs ~/ 1000,
      diggCount: (stats['digg_count'] as num?)?.toInt() ?? 0,
      commentCount: (stats['comment_count'] as num?)?.toInt() ?? 0,
      shareCount: (stats['share_count'] as num?)?.toInt() ?? 0,
      collectCount: (stats['collect_count'] as num?)?.toInt() ?? 0,
      playCount: (stats['play_count'] as num?)?.toInt() ?? 0,
      author: user(j['author']),
      musicTitle: m(j['music'])['title']?.toString(),
      musicId: m(j['music'])['id_str']?.toString() ??
          m(j['music'])['id']?.toString(),
      musicUrl: firstUrl(m(m(j['music'])['play_url'])['url_list']),
      musicAuthor: m(j['music'])['author']?.toString(),
      isLiked: j['is_liked'] == true || j['is_liked'] == 1,
      isCollected: j['is_collected'] == true || j['is_collected'] == 1,
      tags: tags,
      images: imageList,
      isImagePost: imageList.isNotEmpty,
      createTime: DateTime.fromMillisecondsSinceEpoch(
        ((j['create_time'] as num?)?.toInt() ?? 0) * 1000,
      ),
    );
  }

  static Comment comment(dynamic raw) {
    final j = m(raw);
    final replies = l(j['reply_comment']).map(comment).toList();
    return Comment(
      id: '${j['cid'] ?? ''}',
      awemeId: '${j['aweme_id'] ?? ''}',
      text: '${j['text'] ?? ''}',
      user: user(j['user']),
      diggCount: (j['digg_count'] as num?)?.toInt() ?? 0,
      isLiked: j['is_client_digg'] == true || j['user_digged'] == 1,
      replyCount: (j['reply_comment_total'] as num?)?.toInt() ?? replies.length,
      createTime: DateTime.fromMillisecondsSinceEpoch(
        ((j['create_time'] as num?)?.toInt() ?? 0) * 1000,
      ),
      replyToNickname: m(j['reply_to_user'])['nickname']?.toString(),
      replies: replies,
    );
  }

  static Conversation conversation(dynamic raw) {
    final j = m(raw);
    final last = m(j['last_message']);
    return Conversation(
      sessionId: '${j['conversation_id'] ?? j['session_id'] ?? ''}',
      peer: user(j['peer_user']),
      lastText: '${last['content'] ?? ''}',
      unread: (j['unread_count'] as num?)?.toInt() ?? 0,
      updateTime: DateTime.fromMillisecondsSinceEpoch(
        ((j['updated_time'] as num?)?.toInt() ?? 0) * 1000,
      ),
    );
  }

  static MessageItem message(dynamic raw, {String sessionId = ''}) {
    final j = m(raw);
    return MessageItem(
      id: '${j['server_message_id'] ?? j['message_id'] ?? ''}',
      sessionId: sessionId,
      fromMe: false,
      text:
          '${m(j['content']).isNotEmpty ? m(j['content'])['text'] : j['content'] ?? ''}',
      time: DateTime.fromMillisecondsSinceEpoch(
        ((j['created_at'] as num?)?.toInt() ?? 0) * 1000,
      ),
    );
  }

  static NotificationItem notice(dynamic raw) {
    final j = m(raw);
    return NotificationItem(
      id: '${j['id'] ?? j['notice_id'] ?? ''}',
      type: switch ('${j['type'] ?? ''}') {
        'like' => NoticeType.like,
        'comment' => NoticeType.comment,
        'at' => NoticeType.at,
        'follow' => NoticeType.follow,
        _ => NoticeType.system,
      },
      user: user(j['user']),
      text: '${j['content'] ?? j['text'] ?? ''}',
      cover: firstUrl(j['aweme']?['cover']?['url_list']),
      time: DateTime.fromMillisecondsSinceEpoch(
        ((j['create_time'] as num?)?.toInt() ?? 0) * 1000,
      ),
      unread: j['is_read'] != true,
    );
  }
}
