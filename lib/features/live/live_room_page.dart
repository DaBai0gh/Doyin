import 'package:fijkplayer/fijkplayer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/live.dart';
import '../../widgets/cover_image.dart';

/// 直播间。FLV/HLS 都交给 fijkplayer（ijkplayer 内核），不用外部播放器。
class LiveRoomPage extends StatefulWidget {
  const LiveRoomPage({super.key, required this.room});

  final LiveRoom room;

  @override
  State<LiveRoomPage> createState() => _LiveRoomPageState();
}

class _LiveRoomPageState extends State<LiveRoomPage> {
  final FijkPlayer _player = FijkPlayer();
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
    _player.addListener(_onState);
    try {
      await _player.setDataSource(url, autoPlay: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _err = '$e';
      });
    }
  }

  void _onState() {
    if (!mounted) return;
    final s = _player.value.state;
    if (s == FijkState.started || s == FijkState.paused) {
      if (_loading) setState(() => _loading = false);
    } else if (s == FijkState.error) {
      setState(() {
        _loading = false;
        _err = '拉流失败：${_player.value.exception.message}';
      });
    }
  }

  @override
  void dispose() {
    _player.removeListener(_onState);
    _player.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.room;
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => setState(() {
          if (_player.value.state == FijkState.started) {
            _player.pause();
          } else {
            _player.start();
          }
        }),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FijkView(
              player: _player,
              color: Colors.black,
              fit: FijkFit.contain,
            ),
            if (_loading) CoverImage(url: r.cover),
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
                    ],
                  ),
                ),
              ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 6,
              left: 6,
              child: IconButton(
                icon: const Icon(Icons.arrow_back_ios_new,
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
