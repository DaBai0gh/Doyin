import 'package:flutter/foundation.dart';

import '../data/api/douyin_api.dart';
import '../data/models/message.dart';

/// 消息中心：私信会话 + 通知流
class MessageController extends ChangeNotifier {
  MessageController({required this.api});

  final DouyinApi api;

  final List<Conversation> conversations = [];
  final List<NotificationItem> notices = [];
  bool loading = false;
  String? conversationError;
  String? noticeError;

  int get unreadTotal =>
      conversations.fold(0, (s, c) => s + c.unread) +
      notices.where((n) => n.unread).length;

  Future<void> load() async {
    if (loading) return;
    loading = true;
    conversationError = null;
    noticeError = null;
    notifyListeners();
    try {
      try {
        final page =
            await api.conversations().timeout(const Duration(seconds: 20));
        conversations
          ..clear()
          ..addAll(page.items);
      } catch (_) {
        conversationError = '私信加载失败，请刷新或重新登录';
      }
      try {
        final ns =
            await api.notifications().timeout(const Duration(seconds: 20));
        notices
          ..clear()
          ..addAll(ns);
      } catch (_) {
        noticeError = '互动通知加载失败，请刷新或重新登录';
      }
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  void markConversationRead(String sessionId) {
    final i = conversations.indexWhere((c) => c.sessionId == sessionId);
    if (i < 0 || conversations[i].unread == 0) return;
    final c = conversations[i];
    conversations[i] = Conversation(
      sessionId: c.sessionId,
      peer: c.peer,
      lastText: c.lastText,
      updateTime: c.updateTime,
      unread: 0,
    );
    notifyListeners();
  }

  void markAllNoticesRead() {
    for (var i = 0; i < notices.length; i++) {
      final n = notices[i];
      if (!n.unread) continue;
      notices[i] = NotificationItem(
        id: n.id,
        type: n.type,
        user: n.user,
        text: n.text,
        cover: n.cover,
        time: n.time,
        unread: false,
      );
    }
    notifyListeners();
  }
}
