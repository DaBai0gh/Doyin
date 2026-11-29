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

  int get unreadTotal =>
      conversations.fold(0, (s, c) => s + c.unread) +
      notices.where((n) => n.unread).length;

  Future<void> load() async {
    loading = true;
    notifyListeners();
    try {
      final page = await api.conversations();
      conversations
        ..clear()
        ..addAll(page.items);
      final ns = await api.notifications();
      notices
        ..clear()
        ..addAll(ns);
    } catch (_) {
      // 静默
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
