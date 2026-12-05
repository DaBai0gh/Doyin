import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../data/models/video.dart';
import '../../state/video_pool.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/marquee_text.dart';
import 'widgets/action_rail.dart';
import 'widgets/play_progress.dart';

/// 一屏视频：单击暂停、双击点赞、长按 2 倍速、右滑进主页、底部拖进度。
class VideoCard extends StatefulWidget {
  const VideoCard({
    super.key,
    required this.video,
    required this.active,
    required this.onLike,
    required this.onComment,
    required this.onCollect,
    required this.onShare,
    required this.onFollow,
    required this.onOpenProfile,
    required this.onMore,
    required this.onMusic,
    required this.onLongPressMenu,
  });

  final VideoItem video;
  final bool active;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onCollect;
  final VoidCallback onShare;
  final VoidCallback onFollow;
  final VoidCallback onOpenProfile;
  final VoidCallback onMore;
  final VoidCallback onMusic;
  final VoidCallback onLongPressMenu;

  @override
  State<VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<VideoCard> {
  VideoPlayerController? _controller;
  bool _failed = false;
  bool _paused = false;
  bool _boosting = false;
  bool _showHeart = false;
  double _speed = 1.0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant VideoCard old) {
    super.didUpdateWidget(old);
    if (old.video.id != widget.video.id) {
      _controller = null;
      _failed = false;
      _load();
      return;
    }
    if (!old.active && widget.active) {
      _resume();
    } else if (old.active && !widget.active) {
      _controller?.pause();
    }
  }

  Future<void> _load() async {
    final url = widget.video.playUrl;
    if (url.isEmpty) {
      if (mounted) setState(() => _failed = true);
      return;
    }
    try {
      final pool = context.read<VideoPool>();
      final c = await pool.acquire(widget.video.id, url);
      if (!mounted) return;
      setState(() => _controller = c);
      if (widget.active) _resume();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _resume() {
    final c = _controller;
    if (c == null) return;
    final settings = context.read<PlaySettings>();
    c.setVolume(settings.muted ? 0 : 1);
    c.setPlaybackSpeed(_boosting ? Const.longPressSpeed : _speed);
    if (settings.autoPlay) {
      c.play();
      if (_paused) setState(() => _paused = false);
    }
  }

  void _togglePause() {
    final c = _controller;
    if (c == null) return;
    setState(() => _paused = !_paused);
    if (_paused) {
      c.pause();
    } else {
      c.play();
    }
  }

  void _onDoubleTap() {
    HapticFeedback.lightImpact();
    setState(() => _showHeart = true);
    Timer(Const.doubleTapLikeAnim, () {
      if (mounted) setState(() => _showHeart = false);
    });
    if (!widget.video.isLiked) widget.onLike();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_failed) {
          setState(() {
            _failed = false;
            _controller = null;
          });
          _load();
          return;
        }
        _togglePause();
      },
      onDoubleTap: _onDoubleTap,
      onLongPressStart: (_) {
        setState(() => _boosting = true);
        _controller?.setPlaybackSpeed(Const.longPressSpeed);
      },
      onLongPressEnd: (_) {
        setState(() => _boosting = false);
        _controller?.setPlaybackSpeed(_speed);
        // 长按松手才弹菜单，普通点击不会
        widget.onLongPressMenu();
      },
      onHorizontalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) > 450) widget.onOpenProfile();
      },
      child: Container(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ---------- 画面 ----------
            _buildPlayer(v),

            // ---------- 顶部/底部渐隐遮罩，保证文字可读 ----------
            const IgnorePointer(child: _Scrim()),

            // ---------- 左下文案 ----------
            Positioned(
              left: T.gutter,
              right: T.railWidth,
              bottom: 78,
              child: _VideoMeta(
                video: v,
                onOpenProfile: widget.onOpenProfile,
                onMusic: widget.onMusic,
              ),
            ),

            // ---------- 右侧互动 ----------
            Positioned(
              right: 4,
              bottom: 92,
              child: ActionRail(
                video: v,
                onLike: widget.onLike,
                onComment: widget.onComment,
                onCollect: widget.onCollect,
                onShare: widget.onShare,
                onFollow: widget.onFollow,
                onOpenProfile: widget.onOpenProfile,
                onMusic: widget.onMusic,
              ),
            ),

            // ---------- 暂停图标 ----------
            if (_paused && _controller != null)
              const IgnorePointer(
                child: Center(
                  child: Icon(
                    Icons.play_arrow_rounded,
                    size: 84,
                    color: Colors.white70,
                  ),
                ),
              ),

            // ---------- 双击红心 ----------
            if (_showHeart)
              const IgnorePointer(child: Center(child: _HeartBurst())),

            // ---------- 2 倍速提示 ----------
            if (_boosting)
              Positioned(
                top: 60,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      '2× 倍速中',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ),

            // ---------- 进度条（贴在悬浮底栏上沿，不被遮）----------
            if (_controller != null)
              Positioned(
                left: 0,
                right: 0,
                bottom: 74,
                child: PlayProgress(controller: _controller!),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayer(VideoItem v) {
    final c = _controller;
    if (c == null || !c.value.isInitialized) {
      return Stack(
        fit: StackFit.expand,
        children: [
          CoverImage(url: v.cover),
          if (!_failed)
            const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white38,
                ),
              ),
            ),
          if (_failed)
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi_off, color: Colors.white54, size: 36),
                  SizedBox(height: 8),
                  Text(
                    '视频加载失败，点一下重试',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
        ],
      );
    }
    // 竖屏（含方形）铺满裁切；横屏按原始比例居中，不裁画面
    final ar = c.value.size.width / c.value.size.height;
    final landscape = ar > 1.05;
    return Center(
      child: AspectRatio(
        aspectRatio: ar,
        child: FittedBox(
          fit: landscape ? BoxFit.contain : BoxFit.cover,
          child: SizedBox(
            width: c.value.size.width,
            height: c.value.size.height,
            child: VideoPlayer(c),
          ),
        ),
      ),
    );
  }
}

class _Scrim extends StatelessWidget {
  const _Scrim();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.black.withOpacity(0.35),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withOpacity(0.55),
          ],
          stops: const [0, 0.18, 0.62, 1],
        ),
      ),
    );
  }
}

class _VideoMeta extends StatelessWidget {
  const _VideoMeta({
    required this.video,
    required this.onOpenProfile,
    required this.onMusic,
  });

  final VideoItem video;
  final VoidCallback onOpenProfile;
  final VoidCallback onMusic;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onOpenProfile,
          child: Text(
            video.author.nickname,
            style: const TextStyle(
              color: Colors.white,
              fontSize: T.fs15,
              fontWeight: FontWeight.w600,
              height: 1.2,
              shadows: T.scrim,
            ),
          ),
        ),
        const SizedBox(height: T.x2),
        Text(
          video.desc,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: T.fs14,
            height: 1.4,
            shadows: T.scrim,
          ),
        ),
        const SizedBox(height: T.x2),
        GestureDetector(
          onTap: onMusic,
          child: Row(
            children: [
              const Icon(Icons.music_note, size: 14, color: Colors.white),
              const SizedBox(width: 4),
              Expanded(
                child: MarqueeText(
                  text: video.musicTitle ?? '原声 - ${video.author.nickname}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: T.fs12,
                    height: 1.2,
                    shadows: T.scrim,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeartBurst extends StatefulWidget {
  const _HeartBurst();

  @override
  State<_HeartBurst> createState() => _HeartBurstState();
}

class _HeartBurstState extends State<_HeartBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 650),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeOutBack.transform(_c.value.clamp(0.0, 1.0));
        return Opacity(
          opacity: (1 - _c.value).clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.4 + t * 0.9,
            child: const Icon(
              Icons.favorite,
              color: AppColors.like,
              size: 120,
              shadows: [Shadow(color: Colors.black26, blurRadius: 12)],
            ),
          ),
        );
      },
    );
  }
}
