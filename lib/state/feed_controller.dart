import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../data/api/douyin_api.dart';
import '../data/models/video.dart';

/// 一个信息流（推荐/关注/朋友）的状态机：
/// 加载、翻页、乐观更新互动、去重、错误重试。
class FeedController extends ChangeNotifier {
  FeedController({required this.api, required this.type});

  final DouyinApi api;
  final FeedType type;

  final List<VideoItem> _videos = [];
  List<VideoItem> get videos => List.unmodifiable(_videos);

  bool _loading = false;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _cursor;
  String? _error;
  int _current = 0;

  /// 切到某条视频时的回调（用于记录观看历史）
  void Function(VideoItem video)? onWatch;

  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get hasMore => _hasMore;
  String? get error => _error;
  int get currentIndex => _current;
  VideoItem? get current =>
      _videos.isEmpty ? null : _videos[_current.clamp(0, _videos.length - 1)];

  void onPageChanged(int index) {
    if (index == _current) {
      return;
    }
    _current = index;
    if (index < _videos.length) onWatch?.call(_videos[index]);
    notifyListeners();
    // 快到底了自动续页
    if (index >= _videos.length - 3) loadMore();
  }

  Future<void> refresh() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final page = await api.feed(type: type, count: Const.pageSize);
      _videos
        ..clear()
        ..addAll(page.items);
      _cursor = page.cursor;
      _hasMore = page.hasMore;
      _current = 0;
    } catch (e) {
      _error = '加载失败：$e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_loadingMore || _loading || !_hasMore) {
      return;
    }
    _loadingMore = true;
    notifyListeners();
    try {
      final page = await api.feed(
        type: type,
        cursor: _cursor,
        count: Const.pageSize,
      );
      final seen = _videos.map((e) => e.id).toSet();
      _videos.addAll(page.items.where((e) => !seen.contains(e.id)));
      _cursor = page.cursor;
      _hasMore = page.hasMore;
    } catch (_) {
      _hasMore = false;
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  int _indexOf(String id) => _videos.indexWhere((e) => e.id == id);

  void _replace(String id, VideoItem next) {
    final i = _indexOf(id);
    if (i >= 0) {
      _videos[i] = next;
      notifyListeners();
    }
  }

  /// 点赞：先改 UI，再发请求，失败回滚
  Future<void> toggleLike(VideoItem v) async {
    final target = !v.isLiked;
    _replace(
      v.id,
      v.copyWith(isLiked: target, diggCount: v.diggCount + (target ? 1 : -1)),
    );
    try {
      final updated = await api.likeVideo(v.id, target);
      _replace(v.id, updated);
    } catch (_) {
      _replace(v.id, v);
    }
  }

  Future<void> toggleCollect(VideoItem v) async {
    final target = !v.isCollected;
    _replace(
      v.id,
      v.copyWith(
        isCollected: target,
        collectCount: v.collectCount + (target ? 1 : -1),
      ),
    );
    try {
      final updated = await api.collectVideo(v.id, target);
      _replace(v.id, updated);
    } catch (_) {
      _replace(v.id, v);
    }
  }

  Future<void> toggleFollow(VideoItem v) async {
    final target = !v.author.isFollowing;
    final next = v.copyWith();
    _replace(v.id, next);
    try {
      await api.followUser(v.author.uid, target);
      notifyListeners();
    } catch (_) {
      _replace(v.id, v);
    }
  }

  /// 不感兴趣：本地立即移除
  Future<void> notInterested(VideoItem v) async {
    final i = _indexOf(v.id);
    if (i < 0) {
      return;
    }
    _videos.removeAt(i);
    if (_current >= _videos.length)
      _current = _videos.isEmpty ? 0 : _videos.length - 1;
    notifyListeners();
    try {
      await api.notInterested(v.id);
    } catch (_) {
      /* 静默 */
    }
  }

  /// 评论数 +1（发评论后同步）
  void bumpCommentCount(String id) {
    final i = _indexOf(id);
    if (i < 0) {
      return;
    }
    final v = _videos[i];
    _videos[i] = v.copyWith(commentCount: v.commentCount + 1);
    notifyListeners();
  }
}
