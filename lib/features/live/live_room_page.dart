import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/api/dio_douyin_api.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/live.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/avatar.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/traces_loader.dart';

/// 直播间。
///
/// 播放地址只认 HLS（m3u8）：先看列表里带的，没有就现场问
/// `/webcast/room/web/enter/`。两条路都拿不到时**明说**拿不到，
/// 不拿封面假装在播。
class LiveRoomPage extends StatefulWidget {
  const LiveRoomPage({super.key, required this.room});

  final LiveRoom room;

  @override
  State<LiveRoomPage> createState() => _LiveRoomPageState();
}

class _LiveRoomPageState extends State<LiveRoomPage> {
  VideoPlayerController? _c;
  bool _loading = true;
  bool _resolving = true;
  String? _err;
  bool _muted = true; // 直播默认静音进入，和抖音一致
  Timer? _hideTimer;
  bool _chromeVisible = true;

  @override
  void initState() {
    super.initState();
    _start();
    _scheduleHide();
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _c?.dispose();
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _chromeVisible = false);
    });
  }

  void _toggleChrome() {
    setState(() => _chromeVisible = !_chromeVisible);
    if (_chromeVisible) _scheduleHide();
  }

  Future<void> _start() async {
    setState(() {
      _loading = true;
      _resolving = true;
      _err = null;
    });

    var url = widget.room.playUrl;
    if (url == null || url.isEmpty) {
      final api = context.read<DouyinApi>();
      if (api is DioDouyinApi) {
        try {
          url = await api
              .liveStreamUrl(widget.room.id)
              .timeout(const Duration(seconds: 12));
        } catch (_) {
          url = null;
        }
      }
    }
    if (!mounted) return;

    if (url == null || url.isEmpty) {
      setState(() {
        _loading = false;
        _resolving = false;
        _err = '这个直播间暂时拿不到播放地址。\n可能是刚开播、刚下播，或者平台限制了第三方取流。';
      });
      return;
    }

    setState(() => _resolving = false);
    try {
      final c = VideoPlayerController.networkUrl(
        Uri.parse(url),
        httpHeaders: const {
          'Referer': 'https://live.douyin.com/',
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 13; Pixel 7) AppleWebKit/537.36 '
                  '(KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36',
        },
      );
      await c.initialize();
      await c.setLooping(false);
      await c.setVolume(0);
      await c.play();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _c = c;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _err = '拉流失败。可以重试，或复制链接到抖音里看。';
      });
    }
  }

  void _togglePlay() {
    final c = _c;
    if (c == null) return;
    if (c.value.isPlaying) {
      c.pause();
    } else {
      c.play();
    }
    setState(() {});
    _scheduleHide();
  }

  void _toggleMute() {
    final c = _c;
    if (c == null) return;
    setState(() => _muted = !_muted);
    c.setVolume(_muted ? 0 : 1);
    _scheduleHide();
  }

  Future<void> _copyLink() async {
    await Clipboard.setData(
      ClipboardData(text: 'https://live.douyin.com/${widget.room.id}'),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('直播间链接已复制')));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.room;
    final c = _c;
    final ready = c != null && c.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleChrome,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (ready)
              Center(
                child: AspectRatio(
                  aspectRatio: c.value.size.width / c.value.size.height,
                  child: VideoPlayer(c),
                ),
              )
            else
              CoverImage(url: r.cover),

            if (_loading)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const TracesLoader(size: 36),
                    const SizedBox(height: 10),
                    Text(
                      _resolving ? '正在找直播地址…' : '正在连接直播…',
                      style: const TextStyle(
                          fontSize: 12.5, color: Colors.white70),
                    ),
                  ],
                ),
              ),

            if (_err != null)
              _ErrorPane(message: _err!, onRetry: _start, onCopy: _copyLink),

            // 顶部信息条 + 关闭
            AnimatedOpacity(
              opacity: _chromeVisible ? 1 : 0,
              duration: const Duration(milliseconds: 180),
              child: IgnorePointer(
                ignoring: !_chromeVisible,
                child: Container(
                  padding: EdgeInsets.only(
                    top: MediaQuery.of(context).padding.top + 8,
                    left: 10,
                    right: 10,
                    bottom: 12,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xCC000000), Colors.transparent],
                    ),
                  ),
                  child: Row(
                    children: [
                      _RoundIconButton(
                        icon: AppIcons.close,
                        label: '关闭直播间',
                        onTap: () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 10),
                      Avatar(url: r.avatar, size: 36),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              r.nickname.isEmpty ? '直播间' : r.nickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 5, vertical: 1),
                                  decoration: BoxDecoration(
                                    color: AppColors.douyinRed,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text('直播中',
                                      style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.w700,
                                          height: 1.3)),
                                ),
                                const SizedBox(width: 6),
                                const AppIcon(AppIcons.remove_red_eye,
                                    size: 11, color: Colors.white70),
                                const SizedBox(width: 2),
                                Text(Fmt.count(r.online),
                                    style: const TextStyle(
                                        fontSize: 11, color: Colors.white70)),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (ready)
                        _RoundIconButton(
                          icon:
                              _muted ? AppIcons.volume_off : AppIcons.volume_2,
                          label: _muted ? '打开声音' : '静音',
                          onTap: _toggleMute,
                        ),
                    ],
                  ),
                ),
              ),
            ),

            // 底部：播放/暂停 + 输入框占位
            Positioned(
              left: 12,
              right: 12,
              bottom: MediaQuery.of(context).padding.bottom + 12,
              child: AnimatedOpacity(
                opacity: _chromeVisible ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: IgnorePointer(
                  ignoring: !_chromeVisible,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (r.title.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            r.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12.5, color: Colors.white70),
                          ),
                        ),
                      Row(
                        children: [
                          if (ready)
                            _RoundIconButton(
                              icon: c.value.isPlaying
                                  ? AppIcons.pause
                                  : AppIcons.play_triangle,
                              label: c.value.isPlaying ? '暂停' : '播放',
                              onTap: _togglePlay,
                            ),
                          const SizedBox(width: 10),
                          // 输入框只是占位：第三方客户端发不了直播弹幕，不做假发送
                          Expanded(
                            child: Semantics(
                              label: '弹幕输入，第三方客户端不支持发送',
                              child: Container(
                                height: 38,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14),
                                alignment: Alignment.centerLeft,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(.12),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                      color: Colors.white.withOpacity(.16)),
                                ),
                                child: const Text(
                                  '发弹幕…（暂不支持发送）',
                                  style: TextStyle(
                                      fontSize: 12.5, color: Colors.white54),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorPane extends StatelessWidget {
  const _ErrorPane({
    required this.message,
    required this.onRetry,
    required this.onCopy,
  });

  final String message;
  final Future<void> Function() onRetry;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 28),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        decoration: BoxDecoration(
          color: const Color(0xF0161618),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(.10)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppIcon(AppIcons.wifi_off, size: 26, color: Colors.white54),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13, color: Colors.white70, height: 1.55),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FilledButton(onPressed: onRetry, child: const Text('重试')),
                const SizedBox(width: 10),
                TextButton(onPressed: onCopy, child: const Text('复制链接')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(.42),
            shape: BoxShape.circle,
          ),
          child: Center(child: AppIcon(icon, size: 20, color: Colors.white)),
        ),
      ),
    );
  }
}
