import 'package:flutter/foundation.dart';

import 'user.dart';

@immutable
class VideoItem {
  final String id;
  final String desc;
  final String playUrl;
  final String cover;
  final int durationSec;
  final int diggCount;
  final int commentCount;
  final int shareCount;
  final int collectCount;
  final int playCount;
  final User author;
  final String? musicTitle;
  final String? musicId;
  final String? musicUrl;
  final String? musicAuthor;
  final bool isLiked;
  final bool isCollected;
  final List<String> tags;

  /// 图文作品的图片地址（抖音 aweme_type=68）
  final List<String> images;

  /// 图文 / 动图作品
  final bool isImagePost;
  final DateTime createTime;

  VideoItem({
    required this.id,
    required this.desc,
    required this.playUrl,
    required this.cover,
    required this.author,
    this.durationSec = 0,
    this.diggCount = 0,
    this.commentCount = 0,
    this.shareCount = 0,
    this.collectCount = 0,
    this.playCount = 0,
    this.musicTitle,
    this.musicId,
    this.musicUrl,
    this.musicAuthor,
    this.isLiked = false,
    this.isCollected = false,
    this.tags = const [],
    this.images = const [],
    this.isImagePost = false,
    DateTime? createTime,
  }) : createTime = createTime ?? _epoch;

  VideoItem copyWith({
    User? author,
    bool? isLiked,
    bool? isCollected,
    int? diggCount,
    int? commentCount,
    int? collectCount,
    int? shareCount,
  }) =>
      VideoItem(
        id: id,
        desc: desc,
        playUrl: playUrl,
        cover: cover,
        author: author ?? this.author,
        durationSec: durationSec,
        diggCount: diggCount ?? this.diggCount,
        commentCount: commentCount ?? this.commentCount,
        shareCount: shareCount ?? this.shareCount,
        collectCount: collectCount ?? this.collectCount,
        playCount: playCount,
        musicTitle: musicTitle,
        musicId: musicId,
        musicUrl: musicUrl,
        musicAuthor: musicAuthor,
        isLiked: isLiked ?? this.isLiked,
        isCollected: isCollected ?? this.isCollected,
        tags: tags,
        images: images,
        isImagePost: isImagePost,
        createTime: createTime,
      );

  factory VideoItem.fromJson(Map<String, dynamic> j) => VideoItem(
        id: '${j['aweme_id'] ?? j['id'] ?? ''}',
        desc: '${j['desc'] ?? ''}',
        playUrl: '${j['play_url'] ?? ''}',
        cover: '${j['cover'] ?? ''}',
        durationSec: (j['duration'] as num?)?.toInt() ?? 0,
        diggCount: (j['digg_count'] as num?)?.toInt() ?? 0,
        commentCount: (j['comment_count'] as num?)?.toInt() ?? 0,
        shareCount: (j['share_count'] as num?)?.toInt() ?? 0,
        collectCount: (j['collect_count'] as num?)?.toInt() ?? 0,
        playCount: (j['play_count'] as num?)?.toInt() ?? 0,
        author: User.fromJson(
          (j['author'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        musicTitle: j['music_title']?.toString(),
        musicId: j['music_id']?.toString(),
        musicUrl: j['music_url']?.toString(),
        musicAuthor: j['music_author']?.toString(),
        isLiked: j['is_liked'] == true || j['is_liked'] == 1,
        isCollected: j['is_collected'] == true || j['is_collected'] == 1,
        tags: (j['tags'] as List?)?.map((e) => '$e').toList() ?? const [],
      );
}

final DateTime _epoch = DateTime.fromMillisecondsSinceEpoch(0);
