import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../../core/theme/app_colors.dart';

/// 底部播放进度：平时细线，拖动时变粗并显示时间
/// 优化点：可拖拽范围比视觉高度大（14px 手势区），手指不用精准点。
class PlayProgress extends StatefulWidget {
  const PlayProgress({super.key, required this.controller});

  final VideoPlayerController controller;

  @override
  State<PlayProgress> createState() => _PlayProgressState();
}

class _PlayProgressState extends State<PlayProgress> {
  bool _dragging = false;
  double _dragRatio = 0;

  void _seekTo(double ratio) {
    final d = widget.controller.value.duration;
    if (d.inMilliseconds <= 0) return;
    widget.controller.seekTo(
      Duration(
        milliseconds:
            (d.inMilliseconds * ratio).clamp(0, d.inMilliseconds).toInt(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        final total = value.duration.inMilliseconds;
        final pos = value.position.inMilliseconds;
        final played = _dragging
            ? _dragRatio
            : (total <= 0 ? 0.0 : (pos / total).clamp(0.0, 1.0));
        final buffered = total <= 0
            ? 0.0
            : (value.buffered.isEmpty
                    ? 0.0
                    : value.buffered.last.end.inMilliseconds / total)
                .clamp(0.0, 1.0);

        return LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragStart: (d) {
                setState(() {
                  _dragging = true;
                  _dragRatio = (d.localPosition.dx / w).clamp(0.0, 1.0);
                });
              },
              onHorizontalDragUpdate: (d) {
                setState(
                  () => _dragRatio = (d.localPosition.dx / w).clamp(0.0, 1.0),
                );
              },
              onHorizontalDragEnd: (_) {
                _seekTo(_dragRatio);
                setState(() => _dragging = false);
              },
              onTapDown: (d) =>
                  _seekTo((d.localPosition.dx / w).clamp(0.0, 1.0)),
              child: SizedBox(
                height: 16,
                child: Stack(
                  alignment: Alignment.bottomLeft,
                  children: [
                    if (_dragging)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 16,
                        child: Text(
                          '${_fmt(Duration(milliseconds: (total * _dragRatio).round()))}'
                          ' / ${_fmt(value.duration)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            shadows: [
                              Shadow(blurRadius: 4, color: Colors.black54),
                            ],
                          ),
                        ),
                      ),
                    Container(height: _dragging ? 4 : 2, color: Colors.white24),
                    FractionallySizedBox(
                      widthFactor: buffered,
                      child: Container(
                        height: _dragging ? 4 : 2,
                        color: Colors.white38,
                      ),
                    ),
                    FractionallySizedBox(
                      widthFactor: played,
                      child: Container(
                        height: _dragging ? 4 : 2,
                        color: AppColors.douyinRed,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}
