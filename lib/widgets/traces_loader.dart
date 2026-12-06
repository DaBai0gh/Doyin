import 'dart:math' as math;

import 'package:flutter/material.dart';

/// 加载动画：抖音那种转圈。
/// 一个暗色圆底 + 一段白色圆弧匀速扫过，尾端带一点渐隐，
/// 看着就是「正在缓冲」，不是 App 自己的品牌动画。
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
    duration: const Duration(milliseconds: 900),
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
    // 调用点传的是 100~120，直接当直径会很占地方；夹到 44~72
    // 尺寸再大也只是空转，统一压到 28~40，看起来才像抖音的缓冲圈
    final d = widget.size.clamp(28.0, 40.0);
    final stroke = widget.strokeWidth ?? (d <= 48 ? 2.4 : 2.8);
    return SizedBox(
      width: d,
      height: d,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) => CustomPaint(
          painter: _DouyinSpinPainter(turns: _c.value, stroke: stroke),
        ),
      ),
    );
  }
}

class _DouyinSpinPainter extends CustomPainter {
  _DouyinSpinPainter({required this.turns, required this.stroke});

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

    // 转动的弧：约 300°，末端渐隐，和抖音缓冲圈一致
    final sweep = math.pi * 1.62;
    final start = turns * math.pi * 2 - math.pi / 2;
    const segments = 28;
    for (var i = 0; i < segments; i++) {
      final t0 = i / segments;
      final t1 = (i + 1) / segments;
      final alpha = math.pow(t0, 1.8).toDouble();
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        start + sweep * t0,
        sweep * (t1 - t0) + 0.02,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = Colors.white.withOpacity(0.15 + 0.85 * alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DouyinSpinPainter old) =>
      old.turns != turns || old.stroke != stroke;
}
