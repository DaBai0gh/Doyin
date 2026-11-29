import 'package:flutter/foundation.dart';

import '../data/api/douyin_api.dart';
import '../data/models/comment.dart';

/// 评论区状态：一级列表 + 二级展开 + 发送 + 点赞
class CommentController extends ChangeNotifier {
  CommentController({required this.api, required this.awemeId});

  final DouyinApi api;
  final String awemeId;

  final List<Comment> _comments = [];
  List<Comment> get comments => List.unmodifiable(_comments);

  bool _loading = false;
  bool _sending = false;
  bool _hasMore = true;
  String? _cursor;
  String? _error;
  Comment? _replyTarget;

  bool get loading => _loading;
  bool get sending => _sending;
  bool get hasMore => _hasMore;
  String? get error => _error;
  Comment? get replyTarget => _replyTarget;
  int get total => _comments.length;

  void setReplyTarget(Comment? c) {
    _replyTarget = c;
    notifyListeners();
  }

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final page = await api.comments(awemeId);
      _comments
        ..clear()
        ..addAll(page.items);
      _cursor = page.cursor;
      _hasMore = page.hasMore;
    } catch (e) {
      _error = '评论加载失败：$e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_loading || !_hasMore) return;
    _loading = true;
    notifyListeners();
    try {
      final page = await api.comments(awemeId, cursor: _cursor);
      final seen = _comments.map((e) => e.id).toSet();
      _comments.addAll(page.items.where((e) => !seen.contains(e.id)));
      _cursor = page.cursor;
      _hasMore = page.hasMore;
    } catch (_) {
      _hasMore = false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> send(String text) async {
    final t = text.trim();
    if (t.isEmpty || _sending) return;
    _sending = true;
    notifyListeners();
    try {
      final c = await api.postComment(awemeId, t, replyToCid: _replyTarget?.id);
      _comments.insert(0, c);
      _replyTarget = null;
    } finally {
      _sending = false;
      notifyListeners();
    }
  }

  Future<void> toggleLike(Comment c) async {
    final i = _comments.indexWhere((e) => e.id == c.id);
    if (i < 0) return;
    final target = !c.isLiked;
    _comments[i] = c.copyWith(
      isLiked: target,
      diggCount: c.diggCount + (target ? 1 : -1),
    );
    notifyListeners();
    try {
      // 只确认成功，不用返回值覆盖（接口不一定回完整评论体）
      await api.likeComment(c.id, target);
    } catch (_) {
      final j = _comments.indexWhere((e) => e.id == c.id);
      if (j >= 0) {
        _comments[j] = c;
        notifyListeners();
      }
    }
  }

  /// 展开/收起二级评论
  Future<void> toggleReplies(Comment c) async {
    final i = _comments.indexWhere((e) => e.id == c.id);
    if (i < 0) return;
    if (c.replies.isNotEmpty) {
      _comments[i] = c.copyWith(replies: const []);
      notifyListeners();
      return;
    }
    final page = await api.replies(awemeId, c.id);
    _comments[i] = c.copyWith(replies: page.items);
    notifyListeners();
  }
}
