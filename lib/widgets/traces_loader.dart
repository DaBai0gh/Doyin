import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 轻量缓冲指示器；开启减少动画时显示静态圆弧。
class TracesLoader extends StatefulWidget {
  const TracesLoader({super.key, this.size = 120, this.strokeWidth});

  /// 圆的直径
  final double size;

  /// 线宽，默认按直径算
  final double? strokeWidth;

  @override
  State<TracesLoader> createState() => _TracesLoaderState();
}

class _TracesLoaderState extends State<TracesLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
      _c.value = 0.25;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.size.clamp(28.0, 40.0);
    final stroke = (widget.strokeWidth ?? 2.4).clamp(1.0, d / 4);
    return Semantics(
      label: '加载中',
      child: SizedBox(
        width: d,
        height: d,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) => CustomPaint(
            painter: _TracesSpinPainter(turns: _c.value, stroke: stroke),
          ),
        ),
      ),
    );
  }
}

class _TracesSpinPainter extends CustomPainter {
  _TracesSpinPainter({required this.turns, required this.stroke});

  final double turns;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = (math.min(size.width, size.height) - stroke) / 2;
    final center = rect.center;

    // 底：半透明黑圆，视频上也能看清
    canvas.drawCircle(
      center,
      radius + stroke / 2,
      Paint()..color = const Color(0x59000000),
    );

    // 轨道
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = const Color(0x33FFFFFF),
    );

    // 单段圆弧保持安静、清晰，也减少每帧绘制次数。
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      turns * math.pi * 2 - math.pi / 2,
      math.pi * 1.35,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _TracesSpinPainter old) =>
      old.turns != turns || old.stroke != stroke;
}
