import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../data/api/dio_douyin_api.dart' show DouyinAuthException;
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
      _videos.clear();
      _cursor = null;
      _hasMore = true;
      final seen = <String>{};
      // 游客态单次只回 2~6 条，连续拉几次凑一屏
      for (var round = 0; round < 3 && _videos.length < 6; round++) {
        final page =
            await api.feed(type: type, cursor: _cursor, count: Const.pageSize);
        for (final v in page.items) {
          if (!_playable(v)) continue; // 黑卡直接跳过
          if (seen.add(v.id)) _videos.add(v);
        }
        _cursor = page.cursor;
        _hasMore = page.hasMore;
        if (page.items.isEmpty) break;
      }
      _current = 0;
      if (_videos.isEmpty) {
        _error = '没拿到内容，去设置里点「连接诊断」看看';
      }
    } catch (e) {
      _error = _describe(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_loadingMore || _loading || !_hasMore) return;
    _loadingMore = true;
    notifyListeners();
    var emptyRounds = 0;
    try {
      final seen = _videos.map((e) => e.id).toSet();
      // 游客态经常回空包，重试几次再放弃
      for (var round = 0; round < 3; round++) {
        final page =
            await api.feed(type: type, cursor: _cursor, count: Const.pageSize);
        _cursor = page.cursor;
        final fresh = page.items
            .where((e) => !seen.contains(e.id) && _playable(e))
            .toList();
        for (final v in fresh) {
          seen.add(v.id);
          _videos.add(v);
        }
        if (fresh.isNotEmpty) break;
        emptyRounds++;
        if (emptyRounds >= 2) {
          _hasMore = false;
          break;
        }
      }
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

  /// 点赞：先改 UI，再发请求，失败回滚。
  /// 不回写接口返回的整个对象——detail 接口常不带播放地址，
  /// 回写会把 playUrl 冲掉导致视频变黑。
  Future<void> toggleLike(VideoItem v) async {
    final target = !v.isLiked;
    _replace(
      v.id,
      v.copyWith(isLiked: target, diggCount: v.diggCount + (target ? 1 : -1)),
    );
    try {
      await api.likeVideo(v.id, target);
    } catch (e) {
      _replace(v.id, v);
      lastWriteError = _human(e);
      notifyListeners();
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
      await api.collectVideo(v.id, target);
    } catch (e) {
      _replace(v.id, v);
      lastWriteError = _human(e);
      notifyListeners();
    }
  }

  /// 最近一次写操作失败的原因，UI 读它弹一次提示后清空
  String? lastWriteError;

  String _human(Object e) {
    final text = e.toString();
    if (text.contains('status_code=8') || text.contains('未登录')) {
      return '登录状态失效，这次操作没保存';
    }
    if (text.contains('429')) return '操作太频繁，等一会再试';
    return '操作没成功，稍后再试';
  }

  /// 一条作品至少要有视频地址或图片，否则卡片只能显示「加载失败」
  bool _playable(VideoItem v) => v.playUrl.isNotEmpty || v.images.isNotEmpty;

  /// 关注/取关：先本地翻状态（红加号立刻消失），失败再回滚。
  Future<void> toggleFollow(VideoItem v) async {
    final target = !v.author.isFollowing;
    _replace(v.id, v.copyWith(author: v.author.copyWith(isFollowing: target)));
    try {
      final user = await api.followUser(v.author.uid, target);
      // 用接口回来的真实数据，但保持本地已经翻过的关注状态
      _replace(
        v.id,
        v.copyWith(
          author: user.isFollowing == target
              ? user
              : user.copyWith(isFollowing: target),
        ),
      );
    } catch (_) {
      _replace(v.id, v);
      rethrow;
    }
  }

  /// 不感兴趣：本地立即移除
  Future<void> notInterested(VideoItem v) async {
    final i = _indexOf(v.id);
    if (i < 0) {
      return;
    }
    _videos.removeAt(i);
    if (_current >= _videos.length) {
      _current = _videos.isEmpty ? 0 : _videos.length - 1;
    }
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

/// 把异常翻成人话：登录态问题要用户去重新登录，接口问题要说清是接口
String _describe(Object e) {
  if (e is DouyinAuthException) return '登录态失效，请重新登录';
  final text = '$e';
  if (text.contains('status_code=8')) return '登录态失效，请重新登录';
  if (text.contains('2483')) return '这个操作需要登录抖音';
  if (text.contains('404')) return text;
  return '加载失败：$text';
}
