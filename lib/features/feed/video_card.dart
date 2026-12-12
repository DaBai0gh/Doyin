import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../core/theme/navigation_metrics.dart';
import '../../data/models/video.dart';
import '../../state/video_pool.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/traces_loader.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/marquee_text.dart';
import 'widgets/action_rail.dart';
import 'widgets/image_post_view.dart';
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
    this.onSkip,
  });

  final VideoItem video;
  final bool active;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onCollect;
  final Future<void> Function() onShare;
  final VoidCallback onFollow;
  final VoidCallback onOpenProfile;
  final VoidCallback onMore;
  final Future<void> Function() onMusic;
  final Future<void> Function() onLongPressMenu;

  /// 没有可播放地址时翻到下一条
  final VoidCallback? onSkip;

  @override
  State<VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<VideoCard> with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  bool _failed = false;
  bool _noUrl = false;
  bool _paused = false;
  bool _boosting = false;
  bool _showHeart = false;
  PlaySettings? _settings;
  bool _visible = true;
  bool _modalOpen = false;
  bool _inForeground = WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  double get _speed => _settings?.speed ?? 1.0;

  /// 横滑起手位置（做边缘保护）
  double _dragStartX = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final settings = context.read<PlaySettings>();
    if (_settings != settings) {
      _settings?.removeListener(_applySettings);
      _settings = settings;
      settings.addListener(_applySettings);
    }
    _visible = TickerMode.of(context);
    if (!_visible) {
      _controller?.pause();
    } else if (widget.active && !_modalOpen) {
      _resume();
    }
  }

  void _applySettings() {
    _controller?.setVolume(_settings!.muted ? 0 : 1);
    _controller?.setPlaybackSpeed(_boosting ? Const.longPressSpeed : _speed);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _inForeground = state == AppLifecycleState.resumed;
    if (!_inForeground) {
      _controller?.pause();
    } else if (widget.active && _visible && !_paused && !_modalOpen) {
      _resume();
    }
  }

  Future<void> _runModal(Future<void> Function() action) async {
    final wasPlaying = _controller?.value.isPlaying ?? false;
    _modalOpen = true;
    await _controller?.pause();
    try {
      await action();
    } finally {
      _modalOpen = false;
      if (mounted && widget.active && _visible && wasPlaying) _resume();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings?.removeListener(_applySettings);
    _controller?.pause();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant VideoCard old) {
    super.didUpdateWidget(old);
    if (old.video.id != widget.video.id) {
      _controller?.pause();
      _controller = null;
      _failed = false;
      _noUrl = false;
      _paused = false;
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
    if (widget.video.isImagePost) return;
    final id = widget.video.id;
    final url = widget.video.playUrl;
    if (url.isEmpty) {
      // 没有地址的条目重试也没用，单独标出来
      if (mounted) {
        setState(() {
          _failed = true;
          _noUrl = true;
        });
      }
      return;
    }
    try {
      final pool = context.read<VideoPool>();
      final c = await pool.acquire(id, url);
      if (!mounted || widget.video.id != id) return;
      setState(() => _controller = c);
      if (widget.active) _resume();
    } catch (_) {
      if (mounted && widget.video.id == id) setState(() => _failed = true);
    }
  }

  void _resume() {
    final c = _controller;
    if (c == null || !_visible || _modalOpen || !_inForeground) return;
    final settings = context.read<PlaySettings>();
    c.setVolume(settings.muted ? 0 : 1);
    c.setPlaybackSpeed(_boosting ? Const.longPressSpeed : _speed);
    if (settings.autoPlay && !_paused) c.play();
  }

  void _togglePause() {
    final c = _controller;
    if (c == null) return;
    setState(() => _paused = c.value.isPlaying);
    if (_paused) {
      c.pause();
    } else if (_visible && widget.active && _inForeground) {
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
    final captionBottom = NavigationMetrics.captionBottom(context);
    final railBottom = NavigationMetrics.railBottom(context);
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
      // 手势分区（照着抖音的体感，也借鉴 PiliPlus 的手势门控）：
      // 上半屏长按 = 2 倍速（画面轻微放大给出「在动」的反馈）
      // 下半屏长按 = 弹操作菜单
      // 这样和「横滑进主页」「双击点赞」不会互相抢。
      onLongPressStart: (d) {
        final size = context.size;
        final height = size?.height ?? MediaQuery.sizeOf(context).height;
        if (d.localPosition.dy < height * 0.62) {
          HapticFeedback.selectionClick();
          setState(() => _boosting = true);
          _controller?.setPlaybackSpeed(Const.longPressSpeed);
        } else {
          HapticFeedback.lightImpact();
          _runModal(widget.onLongPressMenu);
        }
      },
      onLongPressEnd: (_) {
        if (!_boosting) return;
        setState(() => _boosting = false);
        _controller?.setPlaybackSpeed(_speed);
      },
      onLongPressCancel: () {
        if (!_boosting) return;
        setState(() => _boosting = false);
        _controller?.setPlaybackSpeed(_speed);
      },
      onHorizontalDragStart: (d) {
        _dragStartX = d.globalPosition.dx;
      },
      onHorizontalDragEnd: (d) {
        // 25px 边缘留白：从屏幕边缘起手时不抢系统返回手势
        if (_dragStartX < 25) return;
        if ((d.primaryVelocity ?? 0) > 450) widget.onOpenProfile();
      },
      child: Container(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // ---------- 画面 ----------
            // 长按 2 倍速时轻微放大，给「正在加速」的视觉反馈（抖音同款）
            AnimatedScale(
              scale: _boosting ? 1.02 : 1,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              child: _buildPlayer(v),
            ),

            // ---------- 顶部/底部渐隐遮罩，保证文字可读 ----------
            const IgnorePointer(child: _Scrim()),

            // ---------- 左下文案 ----------
            Positioned(
              left: T.gutter,
              right: T.railWidth,
              bottom: captionBottom,
              child: _VideoMeta(
                video: v,
                onOpenProfile: widget.onOpenProfile,
                onMusic: () => _runModal(widget.onMusic),
                onOptions: () => _runModal(widget.onLongPressMenu),
              ),
            ),

            // ---------- 右侧互动 ----------
            Positioned(
              right: 8,
              bottom: railBottom,
              child: ActionRail(
                video: v,
                onLike: widget.onLike,
                onComment: widget.onComment,
                onCollect: widget.onCollect,
                onShare: () => _runModal(widget.onShare),
                onFollow: widget.onFollow,
                onOpenProfile: widget.onOpenProfile,
                onMusic: () => _runModal(widget.onMusic),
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
                top: MediaQuery.paddingOf(context).top + 56,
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
                left: NavigationMetrics.gutter,
                right: NavigationMetrics.gutter,
                height: NavigationMetrics.progressHitHeight,
                bottom: NavigationMetrics.progressCenter(context) -
                    NavigationMetrics.progressHitHeight / 2,
                child: PlayProgress(
                    controller: _controller!,
                    canResume: () =>
                        widget.active &&
                        _visible &&
                        _inForeground &&
                        !_modalOpen &&
                        !_paused),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayer(VideoItem v) {
    // 图文 / 动图作品：不建播放器，直接看图
    if (v.isImagePost) {
      return ImagePostView(video: v, active: widget.active);
    }
    final c = _controller;
    if (c == null || !c.value.isInitialized) {
      return Stack(
        fit: StackFit.expand,
        children: [
          CoverImage(url: v.cover),
          if (!_failed) const Center(child: TracesLoader(size: 36)),
          if (_failed)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(
                    _noUrl ? AppIcons.videocam_off_outlined : AppIcons.wifi_off,
                    color: Colors.white54,
                    size: 36,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _noUrl ? '这条作品没有可播放地址' : '视频加载失败，点一下重试',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  if (_noUrl)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: TextButton(
                        onPressed: widget.onSkip,
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          backgroundColor: Colors.white24,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 18, vertical: 8),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(999)),
                        ),
                        child:
                            const Text('下一条', style: TextStyle(fontSize: 13)),
                      ),
                    ),
                ],
              ),
            ),
        ],
      );
    }
    // 视频严格按自己的比例显示，绝不裁掉画面。
    // 不是 9:16 的素材（横屏、正方形、4:5）上下会留空，
    // 留空处用封面模糊填充，避免为同一视频重复渲染播放器纹理。
    final videoAspect = c.value.size.width / c.value.size.height;
    final screenAspect = MediaQuery.sizeOf(context).aspectRatio; // 宽 / 高
    final matchesScreen = (videoAspect - screenAspect).abs() < 0.02;

    final video = SizedBox(
      width: c.value.size.width,
      height: c.value.size.height,
      child: VideoPlayer(c),
    );

    if (matchesScreen) {
      return SizedBox.expand(
        child: ClipRect(
          child: FittedBox(fit: BoxFit.cover, child: video),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // 静态封面背景比第二个动态视频纹理更省资源。
        ClipRect(
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: CoverImage(url: v.cover),
          ),
        ),
        const ColoredBox(color: Color(0x66000000)),
        // 前景：完整画面，比例不变
        Center(
          child: AspectRatio(
            aspectRatio: videoAspect,
            child: video,
          ),
        ),
      ],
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
            Colors.black.withOpacity(0.42),
            Colors.transparent,
            Colors.transparent,
            Colors.black.withOpacity(0.78),
          ],
          stops: const [0, 0.2, 0.48, 1],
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
    required this.onOptions,
  });

  final VideoItem video;
  final VoidCallback onOpenProfile;
  final VoidCallback onMusic;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onOpenProfile,
          child: Text(
            '@${video.author.nickname}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w700,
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
            fontSize: 15,
            fontWeight: FontWeight.w500,
            height: 1.4,
            shadows: T.scrim,
          ),
        ),
        const SizedBox(height: T.x2),
        Row(children: [
          Expanded(
              child: Semantics(
                  button: true,
                  label: '试听原声',
                  child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: onMusic,
                      child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 44),
                          child: Row(children: [
                            const AppIcon(AppIcons.music_note,
                                size: 16, color: Colors.white),
                            const SizedBox(width: 6),
                            Expanded(
                                child: MarqueeText(
                                    text: video.musicTitle ??
                                        '原声 - ${video.author.nickname}',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: T.fs12,
                                        height: 1.2,
                                        shadows: T.scrim))),
                          ]))))),
          IconButton(
              tooltip: '播放选项',
              onPressed: onOptions,
              icon: const AppIcon(AppIcons.more_horiz,
                  size: 20, color: Colors.white)),
        ]),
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
    if (MediaQuery.of(context).disableAnimations) {
      return const AppIcon(AppIcons.favorite,
          filled: true, color: AppColors.like, size: 100);
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeOutBack.transform(_c.value.clamp(0.0, 1.0));
        return Opacity(
          opacity: (1 - _c.value).clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.4 + t * 0.9,
            child: const AppIcon(
              AppIcons.favorite,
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
