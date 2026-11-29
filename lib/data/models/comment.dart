import 'package:flutter/foundation.dart';

import 'user.dart';

@immutable
class Comment {
  final String id;
  final String awemeId;
  final String text;
  final User user;
  final int diggCount;
  final bool isLiked;
  final int replyCount;
  final DateTime createTime;
  final String? replyToNickname;
  final List<Comment> replies;

  const Comment({
    required this.id,
    required this.awemeId,
    required this.text,
    required this.user,
    required this.createTime,
    this.diggCount = 0,
    this.isLiked = false,
    this.replyCount = 0,
    this.replyToNickname,
    this.replies = const [],
  });

  Comment copyWith({
    bool? isLiked,
    int? diggCount,
    int? replyCount,
    List<Comment>? replies,
  }) =>
      Comment(
        id: id,
        awemeId: awemeId,
        text: text,
        user: user,
        createTime: createTime,
        diggCount: diggCount ?? this.diggCount,
        isLiked: isLiked ?? this.isLiked,
        replyCount: replyCount ?? this.replyCount,
        replyToNickname: replyToNickname,
        replies: replies ?? this.replies,
      );

  factory Comment.fromJson(Map<String, dynamic> j) => Comment(
        id: '${j['cid'] ?? j['id'] ?? ''}',
        awemeId: '${j['aweme_id'] ?? ''}',
        text: '${j['text'] ?? ''}',
        user: User.fromJson(
          (j['user'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        createTime: DateTime.fromMillisecondsSinceEpoch(
          ((j['create_time'] as num?)?.toInt() ?? 0) * 1000,
        ),
        diggCount: (j['digg_count'] as num?)?.toInt() ?? 0,
        isLiked: j['is_liked'] == true || j['is_liked'] == 1,
        replyCount: (j['reply_count'] as num?)?.toInt() ?? 0,
        replyToNickname:
            (j['reply_to_user'] as Map?)?['nickname']?.toString() ??
                j['reply_to_nickname']?.toString(),
      );
}
