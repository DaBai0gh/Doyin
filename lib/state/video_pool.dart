import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

import '../core/constants.dart';
import '../data/local/local_store.dart';

/// 播放器池：只留几个 controller 存活，滑走就释放。
/// 预加载靠 acquire 提前调用；同一个 key 的并发请求合并成一次。
class VideoPool {
  VideoPool({this.maxAlive = Const.maxAlivePlayers});

  final int maxAlive;
  final Map<String, VideoPlayerController> _alive = {};
  final Map<String, Future<VideoPlayerController>> _inflight = {};
  final List<String> _lru = [];

  bool _disposed = false;

  /// 拿到一个已初始化的 controller（必要时新建）
  Future<VideoPlayerController> acquire(String key, String url) {
    if (_disposed) return Future.error(StateError('播放器池已关闭'));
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
      // 抖音 CDN 校验来源，不带 Referer 直接 403
      httpHeaders: const {
        'Referer': 'https://www.douyin.com/',
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
                '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36',
      },
    );
    try {
      await controller.initialize();
      controller.setLooping(true);
      if (_disposed) {
        throw StateError('播放器池已关闭');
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

/// 播放设置：静音 / 自动播放 / 省流量 / 倍速，落盘持久化
class PlaySettings extends ChangeNotifier {
  bool muted = false;
  bool autoPlay = true;
  bool wifiOnly = false;
  double speed = 1.0;

  static const _kMuted = 'muted';
  static const _kAutoPlay = 'auto_play';
  static const _kWifiOnly = 'wifi_only';

  /// 启动时读回上次的设置
  Future<void> load() async {
    final store = LocalStore.instance;
    muted = await store.getBool(_kMuted);
    autoPlay = await store.getBool(_kAutoPlay, fallback: true);
    wifiOnly = await store.getBool(_kWifiOnly);
    notifyListeners();
  }

  Future<void> setMuted(bool v) async {
    muted = v;
    notifyListeners();
    await LocalStore.instance.setBool(_kMuted, v);
  }

  Future<void> setAutoPlay(bool v) async {
    autoPlay = v;
    notifyListeners();
    await LocalStore.instance.setBool(_kAutoPlay, v);
  }

  Future<void> setWifiOnly(bool v) async {
    wifiOnly = v;
    notifyListeners();
    await LocalStore.instance.setBool(_kWifiOnly, v);
  }

  Future<void> setSpeed(double v) async {
    speed = v;
    notifyListeners();
  }
}
