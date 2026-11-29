import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 抖音那套互动图标：心、气泡、五角星、右向弯箭头。
/// 内置 Material 图标形状对不上，这里按原版轮廓自己画。
enum DyIconType { heart, comment, star, share, play }

class DouyinIcon extends StatelessWidget {
  const DouyinIcon(
    this.type, {
    super.key,
    this.size = 33,
    this.color = Colors.white,
    this.filled = false,
    this.glow = true,
  });

  final DyIconType type;
  final double size;
  final Color color;
  final bool filled;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _DyPainter(type: type, color: color, filled: filled, glow: glow),
    );
  }
}

class _DyPainter extends CustomPainter {
  _DyPainter({
    required this.type,
    required this.color,
    required this.filled,
    required this.glow,
  });

  final DyIconType type;
  final Color color;
  final bool filled;
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    Path p;
    switch (type) {
      case DyIconType.heart:
        p = _heart(s);
      case DyIconType.comment:
        p = _comment(s);
      case DyIconType.star:
        p = _star(s);
      case DyIconType.share:
        p = _share(s);
      case DyIconType.play:
        p = _play(s);
    }

    if (glow) {
      canvas.drawPath(
        p,
        Paint()
          ..color = Colors.black.withOpacity(0.35)
          ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = s * 0.10
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.05),
      );
    }

    final paint = Paint()
      ..color = color
      ..isAntiAlias = true
      ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = s * 0.075
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(p, paint);
  }

  Path _heart(double s) {
    final p = Path();
    p.moveTo(s * 0.50, s * 0.88);
    p.cubicTo(s * 0.18, s * 0.64, s * 0.05, s * 0.47, s * 0.05, s * 0.31);
    p.cubicTo(s * 0.05, s * 0.16, s * 0.17, s * 0.07, s * 0.30, s * 0.07);
    p.cubicTo(s * 0.39, s * 0.07, s * 0.46, s * 0.12, s * 0.50, s * 0.19);
    p.cubicTo(s * 0.54, s * 0.12, s * 0.61, s * 0.07, s * 0.70, s * 0.07);
    p.cubicTo(s * 0.83, s * 0.07, s * 0.95, s * 0.16, s * 0.95, s * 0.31);
    p.cubicTo(s * 0.95, s * 0.47, s * 0.82, s * 0.64, s * 0.50, s * 0.88);
    p.close();
    return p;
  }

  Path _comment(double s) {
    // 圆角气泡 + 左下小尾巴
    final r = s * 0.24;
    final rect = RRect.fromLTRBR(
        s * 0.05, s * 0.10, s * 0.95, s * 0.72, Radius.circular(r));
    final p = Path()..addRRect(rect);
    final tail = Path()
      ..moveTo(s * 0.26, s * 0.70)
      ..lineTo(s * 0.22, s * 0.90)
      ..lineTo(s * 0.44, s * 0.71)
      ..close();
    return Path.combine(PathOperation.union, p, tail);
  }

  Path _star(double s) {
    final p = Path();
    final cx = s * 0.5, cy = s * 0.52;
    final outer = s * 0.46, inner = s * 0.19;
    for (var i = 0; i < 10; i++) {
      final ang = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? outer : inner;
      final x = cx + r * math.cos(ang);
      final y = cy + r * math.sin(ang);
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        p.lineTo(x, y);
      }
    }
    p.close();
    return p;
  }

  Path _share(double s) {
    // 向右的弯箭头，抖音那个转发图标
    final p = Path()
      ..moveTo(s * 0.14, s * 0.66)
      ..cubicTo(s * 0.26, s * 0.30, s * 0.52, s * 0.24, s * 0.74, s * 0.30);
    final head = Path()
      ..moveTo(s * 0.60, s * 0.13)
      ..lineTo(s * 0.86, s * 0.31)
      ..lineTo(s * 0.60, s * 0.49);
    return Path.combine(PathOperation.union, p, head);
  }

  Path _play(double s) {
    return Path()
      ..moveTo(s * 0.34, s * 0.20)
      ..lineTo(s * 0.82, s * 0.50)
      ..lineTo(s * 0.34, s * 0.80)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _DyPainter old) =>
      old.color != color || old.filled != filled || old.type != type;
}
