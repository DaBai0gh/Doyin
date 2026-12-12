import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

/// 44dp 手势区，细轨道与底栏使用同一条左右边线。
class PlayProgress extends StatefulWidget {
  const PlayProgress({super.key, required this.controller, this.canResume});
  final VideoPlayerController controller;
  final bool Function()? canResume;
  @override
  State<PlayProgress> createState() => _PlayProgressState();
}

class _PlayProgressState extends State<PlayProgress> {
  bool _dragging = false;
  bool _resumeAfterSeek = false;
  double _ratio = 0;

  double _at(double x, double width) =>
      width <= 0 ? 0 : (x / width).clamp(0.0, 1.0);
  Future<void> _seek(double ratio) async {
    final duration = widget.controller.value.duration.inMilliseconds;
    if (duration <= 0) return;
    await widget.controller
        .seekTo(Duration(milliseconds: (duration * ratio).round()));
  }

  bool get _mayResume =>
      (widget.canResume?.call() ?? true) &&
      TickerMode.of(context) &&
      (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<VideoPlayerValue>(
        valueListenable: widget.controller,
        builder: (context, value, _) {
          final total = value.duration.inMilliseconds;
          final ratio = _dragging
              ? _ratio
              : total <= 0
                  ? 0.0
                  : (value.position.inMilliseconds / total).clamp(0.0, 1.0);
          final buffered = total <= 0 || value.buffered.isEmpty
              ? 0.0
              : (value.buffered.last.end.inMilliseconds / total)
                  .clamp(0.0, 1.0);
          return Semantics(
            label: '视频进度',
            slider: true,
            value:
                '${_fmt(Duration(milliseconds: (total * ratio).round()))}，共${_fmt(value.duration)}',
            onIncrease:
                total <= 0 ? null : () => _seek((ratio + 0.05).clamp(0, 1)),
            onDecrease:
                total <= 0 ? null : () => _seek((ratio - 0.05).clamp(0, 1)),
            child: LayoutBuilder(
                builder: (context, box) => GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: total <= 0
                          ? null
                          : (d) => _seek(_at(d.localPosition.dx, box.maxWidth)),
                      onHorizontalDragStart: total <= 0
                          ? null
                          : (d) {
                              _resumeAfterSeek = value.isPlaying;
                              widget.controller.pause();
                              setState(() {
                                _dragging = true;
                                _ratio = _at(d.localPosition.dx, box.maxWidth);
                              });
                            },
                      onHorizontalDragUpdate: total <= 0
                          ? null
                          : (d) => setState(() =>
                              _ratio = _at(d.localPosition.dx, box.maxWidth)),
                      onHorizontalDragEnd: total <= 0
                          ? null
                          : (_) async {
                              await _seek(_ratio);
                              if (!mounted) return;
                              final resume = _resumeAfterSeek;
                              _resumeAfterSeek = false;
                              setState(() => _dragging = false);
                              if (resume && _mayResume)
                                await widget.controller.play();
                            },
                      onHorizontalDragCancel: () {
                        if (!_dragging) return;
                        final resume = _resumeAfterSeek;
                        _resumeAfterSeek = false;
                        setState(() => _dragging = false);
                        if (resume && _mayResume) widget.controller.play();
                      },
                      child: SizedBox(
                          height: 44,
                          child: Stack(
                              clipBehavior: Clip.none,
                              alignment: Alignment.bottomLeft,
                              children: [
                                if (_dragging)
                                  Positioned(
                                      left: 0,
                                      right: 0,
                                      bottom: 30,
                                      child: Center(
                                          child: DecoratedBox(
                                              decoration: BoxDecoration(
                                                  color:
                                                      const Color(0xDD17171A),
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                          12)),
                                              child: Padding(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                          horizontal: 12,
                                                          vertical: 8),
                                                  child: Text(
                                                      '${_fmt(Duration(milliseconds: (total * ratio).round()))} / ${_fmt(value.duration)}',
                                                      style: const TextStyle(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontFeatures: [
                                                            FontFeature
                                                                .tabularFigures()
                                                          ])))))),
                                ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: SizedBox(
                                        height: _dragging ? 5 : 2,
                                        child: Stack(children: [
                                          const Positioned.fill(
                                              child: ColoredBox(
                                                  color: Color(0x55FFFFFF))),
                                          FractionallySizedBox(
                                              widthFactor: buffered,
                                              heightFactor: 1,
                                              child: const ColoredBox(
                                                  color: Color(0x88FFFFFF))),
                                          FractionallySizedBox(
                                              widthFactor: ratio,
                                              heightFactor: 1,
                                              child: const ColoredBox(
                                                  color: Colors.white)),
                                        ]))),
                                if (_dragging)
                                  Positioned(
                                      left: (box.maxWidth - 12) * ratio,
                                      child: Container(
                                          width: 12,
                                          height: 12,
                                          decoration: const BoxDecoration(
                                              color: Colors.white,
                                              shape: BoxShape.circle))),
                              ])),
                    )),
          );
        },
      );

  String _fmt(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}
