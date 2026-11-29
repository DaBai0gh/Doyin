import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 抖音互动图标。按官方轮廓手绘，描边/填充两种状态。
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
    final p = switch (type) {
      DyIconType.heart => _heart(s),
      DyIconType.comment => _comment(s),
      DyIconType.star => _star(s),
      DyIconType.share => _share(s),
      DyIconType.play => _play(s),
    };

    if (glow) {
      canvas.drawPath(
        p,
        Paint()
          ..color = Colors.black.withOpacity(0.30)
          ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = s * 0.13
          ..strokeJoin = StrokeJoin.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * 0.045),
      );
    }

    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..isAntiAlias = true
        ..style = filled ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = s * 0.082
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );
  }

  /// 心形：饱满的桃心，底部收尖
  Path _heart(double s) {
    final p = Path();
    p.moveTo(s * 0.5, s * 0.885);
    p.cubicTo(s * 0.44, s * 0.845, s * 0.055, s * 0.62, s * 0.055, s * 0.335);
    p.cubicTo(s * 0.055, s * 0.155, s * 0.19, s * 0.06, s * 0.315, s * 0.06);
    p.cubicTo(s * 0.40, s * 0.06, s * 0.465, s * 0.11, s * 0.5, s * 0.185);
    p.cubicTo(s * 0.535, s * 0.11, s * 0.60, s * 0.06, s * 0.685, s * 0.06);
    p.cubicTo(s * 0.81, s * 0.06, s * 0.945, s * 0.155, s * 0.945, s * 0.335);
    p.cubicTo(s * 0.945, s * 0.62, s * 0.56, s * 0.845, s * 0.5, s * 0.885);
    p.close();
    return p;
  }

  /// 评论：圆角气泡，左下带小尖角
  Path _comment(double s) {
    final body = RRect.fromLTRBR(
      s * 0.045,
      s * 0.09,
      s * 0.955,
      s * 0.685,
      Radius.circular(s * 0.215),
    );
    final p = Path()..addRRect(body);
    final tail = Path()
      ..moveTo(s * 0.245, s * 0.665)
      ..cubicTo(s * 0.215, s * 0.78, s * 0.185, s * 0.865, s * 0.165, s * 0.925)
      ..cubicTo(s * 0.30, s * 0.855, s * 0.40, s * 0.78, s * 0.465, s * 0.685)
      ..close();
    return Path.combine(PathOperation.union, p, tail);
  }

  /// 收藏：五角星
  Path _star(double s) {
    final p = Path();
    const cx = 0.5, cy = 0.525;
    const outer = 0.475, inner = 0.195;
    for (var i = 0; i < 10; i++) {
      final ang = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? outer : inner;
      final x = s * (cx + r * math.cos(ang));
      final y = s * (cy + r * math.sin(ang));
      if (i == 0) {
        p.moveTo(x, y);
      } else {
        p.lineTo(x, y);
      }
    }
    p.close();
    return p;
  }

  /// 分享：向右的弯箭头
  Path _share(double s) {
    final arc = Path()
      ..moveTo(s * 0.135, s * 0.70)
      ..cubicTo(s * 0.185, s * 0.40, s * 0.36, s * 0.265, s * 0.665, s * 0.275);
    final head = Path()
      ..moveTo(s * 0.555, s * 0.105)
      ..lineTo(s * 0.875, s * 0.30)
      ..lineTo(s * 0.555, s * 0.495);
    return Path.combine(PathOperation.union, arc, head);
  }

  Path _play(double s) {
    return Path()
      ..moveTo(s * 0.30, s * 0.16)
      ..lineTo(s * 0.86, s * 0.5)
      ..lineTo(s * 0.30, s * 0.84)
      ..close();
  }

  @override
  bool shouldRepaint(covariant _DyPainter old) =>
      old.color != color || old.filled != filled || old.type != type;
}
