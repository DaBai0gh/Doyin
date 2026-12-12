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
  bool _disposed = false;
  final Set<String> _replyLoading = {};
  final Set<String> _likeLoading = {};

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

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
      _hasMore = page.hasMore && page.cursor != null;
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
    _error = null;
    notifyListeners();
    try {
      final previousCursor = _cursor;
      final page = await api.comments(awemeId, cursor: _cursor);
      final seen = _comments.map((e) => e.id).toSet();
      _comments.addAll(page.items.where((e) => seen.add(e.id)));
      _cursor = page.cursor;
      _hasMore =
          page.hasMore && page.cursor != null && page.cursor != previousCursor;
    } catch (_) {
      _error = '加载更多失败，请重试';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> send(String text) async {
    final t = text.trim();
    if (t.isEmpty || _sending) return false;
    final target = _replyTarget;
    _sending = true;
    notifyListeners();
    try {
      final c = await api.postComment(awemeId, t, replyToCid: target?.id);
      if (target == null) {
        _comments.insert(0, c);
      } else {
        final i = _comments.indexWhere((e) => e.id == target.id);
        if (i >= 0) {
          final parent = _comments[i];
          _comments[i] = parent.copyWith(
            replyCount: parent.replyCount + 1,
            replies: parent.replies.isEmpty
                ? parent.replies
                : [...parent.replies, c],
          );
        }
      }
      if (_replyTarget?.id == target?.id) _replyTarget = null;
      return true;
    } catch (_) {
      return false;
    } finally {
      _sending = false;
      notifyListeners();
    }
  }

  Future<void> toggleLike(Comment c) async {
    final i = _comments.indexWhere((e) => e.id == c.id);
    if (i < 0 || !_likeLoading.add(c.id)) return;
    c = _comments[i];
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
        _comments[j] = _comments[j].copyWith(
          isLiked: c.isLiked,
          diggCount: c.diggCount,
        );
        notifyListeners();
      }
    } finally {
      _likeLoading.remove(c.id);
    }
  }

  /// 展开/收起二级评论
  Future<bool> toggleReplies(Comment c) async {
    final i = _comments.indexWhere((e) => e.id == c.id);
    if (i < 0 || _replyLoading.contains(c.id)) return true;
    c = _comments[i];
    if (c.replies.isNotEmpty) {
      _comments[i] = c.copyWith(replies: const []);
      notifyListeners();
      return true;
    }
    _replyLoading.add(c.id);
    notifyListeners();
    try {
      final page = await api.replies(awemeId, c.id);
      final j = _comments.indexWhere((e) => e.id == c.id);
      if (j >= 0) _comments[j] = _comments[j].copyWith(replies: page.items);
      return true;
    } catch (_) {
      return false;
    } finally {
      _replyLoading.remove(c.id);
      notifyListeners();
    }
  }

  bool repliesLoading(String id) => _replyLoading.contains(id);
}
