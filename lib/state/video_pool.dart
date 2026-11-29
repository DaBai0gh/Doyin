import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../core/constants.dart';

/// 播放器池：只保留少量存活的 controller（内存与发热的关键）。
///
/// 抖音式信息流的性能要点：
/// 1) 当前页必须秒开 → 提前预加载相邻页
/// 2) 滑走就释放，避免十几个解码器同时吃 CPU
/// 3) 同一个 key 并发请求要合并，避免重复 initialize
class VideoPool {
  VideoPool({this.maxAlive = Const.maxAlivePlayers});

  final int maxAlive;
  final Map<String, VideoPlayerController> _alive = {};
  final Map<String, Future<VideoPlayerController>> _inflight = {};
  final List<String> _lru = [];

  bool _disposed = false;

  /// 拿到一个已初始化的 controller（必要时新建）
  Future<VideoPlayerController> acquire(String key, String url) {
    final existing = _alive[key];
    if (existing != null) {
      _touch(key);
      return Future.value(existing);
    }
    final pending = _inflight[key];
    if (pending != null) return pending;

    final future = _create(key, url);
    _inflight[key] = future;
    return future;
  }

  Future<VideoPlayerController> _create(String key, String url) async {
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(url),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );
    try {
      await controller.initialize();
      controller.setLooping(true);
      if (_disposed) {
        await controller.dispose();
        return controller;
      }
      _alive[key] = controller;
      _touch(key);
      _evictIfNeeded(keep: key);
      return controller;
    } catch (e) {
      await controller.dispose();
      rethrow;
    } finally {
      _inflight.remove(key);
    }
  }

  void _touch(String key) {
    _lru.remove(key);
    _lru.add(key);
  }

  void _evictIfNeeded({required String keep}) {
    while (_alive.length > maxAlive) {
      final victim = _lru.firstWhere((k) => k != keep, orElse: () => '');
      if (victim.isEmpty) return;
      release(victim);
    }
  }

  /// 释放单个
  Future<void> release(String key) async {
    final c = _alive.remove(key);
    _lru.remove(key);
    if (c != null) {
      await c.pause();
      await c.dispose();
    }
  }

  /// 只保留这些 key，其余全释放（切走 Tab / 进详情页时用）
  Future<void> retainOnly(Set<String> keep) async {
    final drop = _alive.keys.where((k) => !keep.contains(k)).toList();
    for (final k in drop) {
      await release(k);
    }
  }

  bool has(String key) => _alive.containsKey(key);

  VideoPlayerController? peek(String key) => _alive[key];

  Future<void> disposeAll() async {
    _disposed = true;
    for (final c in _alive.values) {
      await c.pause();
      await c.dispose();
    }
    _alive.clear();
    _lru.clear();
  }
}

/// 播放设置（静音/自动播放/双击点赞等），App 级共享
class PlaySettings extends ChangeNotifier {
  bool muted = false;
  bool autoPlay = true;
  bool wifiOnly = false;
  double speed = 1.0;

  void toggleMute() {
    muted = !muted;
    notifyListeners();
  }

  void setSpeed(double v) {
    speed = v;
    notifyListeners();
  }
}
