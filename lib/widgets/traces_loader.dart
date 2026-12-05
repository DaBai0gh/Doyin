import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Traces 的品牌加载动画：两条音迹像声波一样流动，
/// 青 → 紫 → 洋红的渐变，和启动图标同一套语言。
class TracesLoader extends StatefulWidget {
  const TracesLoader({super.key, this.size = 120, this.strokeWidth = 5});

  final double size;
  final double strokeWidth;

  @override
  State<TracesLoader> createState() => _TracesLoaderState();
}

class _TracesLoaderState extends State<TracesLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size * 0.7,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          painter: _TracePainter(
            t: _c.value,
            strokeWidth: widget.strokeWidth,
          ),
        ),
      ),
    );
  }
}

class _TracePainter extends CustomPainter {
  _TracePainter({required this.t, required this.strokeWidth});

  final double t;
  final double strokeWidth;

  static const _colors = [
    Color(0xFF25F4EE),
    Color(0xFF4A7DFF),
    Color(0xFF9B4DFF),
    Color(0xFFFF2C85),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final phase = t * 2 * math.pi;

    Path wave(double amp, double freq, double offsetY, double phaseShift) {
      final p = Path();
      for (var x = 0.0; x <= w; x += 2) {
        final u = x / w;
        // 主波 + 二次谐波，做出圆润的回环感
        final y = offsetY +
            math.sin(u * freq * 2 * math.pi + phase + phaseShift) * amp +
            math.sin(u * freq * 4 * math.pi + phase * 1.4 + phaseShift) *
                amp *
                0.28;
        if (x == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      return p;
    }

    final rect = Rect.fromLTWH(0, 0, w, h);
    final shader = const LinearGradient(colors: _colors).createShader(rect);

    // 后面一条更淡的波，制造纵深
    final back = wave(h * 0.16, 0.9, h * 0.52, math.pi * 0.8);
    canvas.drawPath(
      back,
      Paint()
        ..color = _colors[0].withOpacity(0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 0.7
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    // 主线：先用模糊画一层光，再画实线
    final front = wave(h * 0.22, 1.15, h * 0.5, 0);
    canvas.drawPath(
      front,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth * 2.2
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );
    canvas.drawPath(
      front,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );

    // 沿波线跑动的亮珠
    final headX = (t * 1.6 % 1.0) * w;
    final hy =
        h * 0.5 + math.sin(headX / w * 1.15 * 2 * math.pi + phase) * h * 0.22;
    canvas.drawCircle(
      Offset(headX, hy),
      strokeWidth * 1.1,
      Paint()..color = Colors.white.withOpacity(0.9),
    );
  }

  @override
  bool shouldRepaint(covariant _TracePainter old) => old.t != t;
}
