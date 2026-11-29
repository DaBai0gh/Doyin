import 'package:flutter/foundation.dart';

import 'user.dart';

/// 会话（私信列表一行）
@immutable
class Conversation {
  final String sessionId;
  final User peer;
  final String lastText;
  final int unread;
  final DateTime updateTime;

  const Conversation({
    required this.sessionId,
    required this.peer,
    required this.lastText,
    required this.updateTime,
    this.unread = 0,
  });

  factory Conversation.fromJson(Map<String, dynamic> j) => Conversation(
        sessionId: '${j['session_id'] ?? j['id'] ?? ''}',
        peer: User.fromJson(
          (j['peer'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        lastText: '${j['last_text'] ?? ''}',
        unread: (j['unread'] as num?)?.toInt() ?? 0,
        updateTime: DateTime.fromMillisecondsSinceEpoch(
          ((j['update_time'] as num?)?.toInt() ?? 0) * 1000,
        ),
      );
}

/// 消息类型
enum MessageType { text, image, video, system }

@immutable
class MessageItem {
  final String id;
  final String sessionId;
  final bool fromMe;
  final String text;
  final MessageType type;
  final DateTime time;

  const MessageItem({
    required this.id,
    required this.sessionId,
    required this.fromMe,
    required this.text,
    required this.time,
    this.type = MessageType.text,
  });

  factory MessageItem.fromJson(Map<String, dynamic> j) => MessageItem(
        id: '${j['id'] ?? ''}',
        sessionId: '${j['session_id'] ?? ''}',
        fromMe: j['from_me'] == true || j['from_me'] == 1,
        text: '${j['text'] ?? ''}',
        type: MessageType.values.firstWhere(
          (e) => e.name == (j['type'] ?? 'text'),
          orElse: () => MessageType.text,
        ),
        time: DateTime.fromMillisecondsSinceEpoch(
          ((j['time'] as num?)?.toInt() ?? 0) * 1000,
        ),
      );
}

/// 通知（赞/评论/@/粉丝）
enum NoticeType { like, comment, at, follow, system }

@immutable
class NotificationItem {
  final String id;
  final NoticeType type;
  final User user;
  final String text;
  final String? cover;
  final DateTime time;
  final bool unread;

  const NotificationItem({
    required this.id,
    required this.type,
    required this.user,
    required this.text,
    required this.time,
    this.cover,
    this.unread = true,
  });

  factory NotificationItem.fromJson(Map<String, dynamic> j) => NotificationItem(
        id: '${j['id'] ?? ''}',
        type: NoticeType.values.firstWhere(
          (e) => e.name == (j['type'] ?? 'system'),
          orElse: () => NoticeType.system,
        ),
        user: User.fromJson(
          (j['user'] as Map?)?.cast<String, dynamic>() ?? const {},
        ),
        text: '${j['text'] ?? ''}',
        cover: j['cover']?.toString(),
        time: DateTime.fromMillisecondsSinceEpoch(
          ((j['time'] as num?)?.toInt() ?? 0) * 1000,
        ),
        unread: j['unread'] != false,
      );
}
