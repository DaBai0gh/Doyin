import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/live.dart';
import '../../widgets/cover_image.dart';

/// 直播间。优先 HLS；只给 FLV 的房就提示去抖音看。
class LiveRoomPage extends StatefulWidget {
  const LiveRoomPage({super.key, required this.room});

  final LiveRoom room;

  @override
  State<LiveRoomPage> createState() => _LiveRoomPageState();
}

class _LiveRoomPageState extends State<LiveRoomPage> {
  VideoPlayerController? _c;
  bool _loading = true;
  String? _err;

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final url = widget.room.flvUrl ?? widget.room.hlsUrl;
    if (url == null) {
      setState(() {
        _loading = false;
        _err = '没拿到推流地址';
      });
      return;
    }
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
      await c.play();
      if (!mounted) {
        await c.dispose();
        return;
      }
      setState(() {
        _c = c;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _err = '$e';
      });
    }
  }

  @override
  void dispose() {
    _c?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.room;
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () {
          final c = _c;
          if (c == null) return;
          c.value.isPlaying ? c.pause() : c.play();
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_c != null && _c!.value.isInitialized)
              FittedBox(
                fit: BoxFit.contain,
                child: SizedBox(
                  width: _c!.value.size.width,
                  height: _c!.value.size.height,
                  child: VideoPlayer(_c!),
                ),
              )
            else
              CoverImage(url: r.cover),
            if (_loading)
              const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white38),
                ),
              ),
            if (_err != null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_err!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 13, color: Colors.white70)),
                      const SizedBox(height: 14),
                      FilledButton(
                        onPressed: () => Clipboard.setData(
                          ClipboardData(
                              text: 'https://live.douyin.com/${r.id}'),
                        ),
                        child: const Text('复制直播间链接'),
                      ),
                      const SizedBox(height: 8),
                      const Text('复制后到抖音里打开',
                          style: TextStyle(
                              fontSize: 11.5, color: AppColors.textTertiary)),
                    ],
                  ),
                ),
              ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 6,
              left: 6,
              child: IconButton(
                icon: const AppIcon(AppIcons.arrow_back_ios_new,
                    color: Colors.white, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Positioned(
              left: 12,
              bottom: 40,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.nickname,
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600)),
                  if (r.title.isNotEmpty)
                    Text(r.title,
                        style: const TextStyle(
                            fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
