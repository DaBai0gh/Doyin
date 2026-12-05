import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Liquid Glass 的 Flutter 近似实现。
///
/// Apple 的 Liquid Glass 有四件事同时发生：背景被折射（不只是模糊）、
/// 边缘出现随环境变化的镜面高光、材质自动适配明暗、形状在移动时会流变。
/// Flutter 没有系统级玻璃材质，这里用「模糊 + 提饱和的背板折射 + 双层
/// 渐变高光 + 跟随手指的镜面点」把这四点做出来，并遵守 HIG 的两条约束：
/// 只用于浮动功能层，以及在「降低透明度」时退回不透明实色。
class LiquidGlassSurface extends StatefulWidget {
  const LiquidGlassSurface({
    super.key,
    this.child,
    this.radius = 999,
    this.blur = 20,
    this.tint,
    this.specular, // 镜面高光中心（相对本控件的 0..1 位置）
    this.borderRadius,
    this.elevated = true,
  });

  final Widget? child;
  final double radius;
  final double blur;

  /// 额外的着色，例如发布按钮用品牌色玻璃
  final Color? tint;

  /// 手指位置：让高光真的跟着拖动走
  final Offset? specular;

  final BorderRadius? borderRadius;
  final bool elevated;

  @override
  State<LiquidGlassSurface> createState() => _LiquidGlassSurfaceState();
}

class _LiquidGlassSurfaceState extends State<LiquidGlassSurface>
    with SingleTickerProviderStateMixin {
  // 一次扫光，不常驻循环：常驻动画会持续触发模糊重绘，耗电也不好看。
  late final AnimationController _sheen = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );
  bool _played = false;

  @override
  void dispose() {
    _sheen.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_played || MediaQuery.of(context).disableAnimations) return;
    _played = true;
    // 首帧之后再扫，避免和入场动画抢帧
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _sheen.forward(from: 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // HIG：降低透明度 / 高对比度时不能靠玻璃保证可读性，直接给实色
    final opaque = media.disableAnimations || media.highContrast;
    final radius = widget.borderRadius ?? BorderRadius.circular(widget.radius);

    final baseTint = widget.tint ?? const Color(0xFF1A1A1E);

    // 玻璃本体：先给一层足够暗的底，再让背景透上来。
    // 浅色视频上也要保证白字对比度，所以底色比系统 regular 更沉。
    final body = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(baseTint.withOpacity(0.66), Colors.black26),
            Color.alphaBlend(baseTint.withOpacity(0.56), Colors.black38),
          ],
        ),
      ),
      child: widget.child,
    );

    return ClipRRect(
      borderRadius: radius,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (!opaque) ...[
            // 1) 折射：底层压暗 + 提高饱和度，模拟玻璃对色彩的「放大」
            BackdropFilter(
              filter: ui.ImageFilter.compose(
                outer: ui.ImageFilter.blur(
                    sigmaX: widget.blur, sigmaY: widget.blur),
                inner: ui.ColorFilter.matrix(_saturate(1.55)),
              ),
              child: const SizedBox.expand(),
            ),
            // 2) 边缘透镜：只在靠近边缘的地方再模糊一层，做出边沿被「弯」的感觉
            const _EdgeLens(),
          ],
          body,
          // 3) 镜面高光：顶部弧形亮边 + 跟随手指/拖动的高光点
          IgnorePointer(
            child: _SpecularOverlay(specular: widget.specular),
          ),
          // 4) 一点点流动感，极慢，不影响阅读
          if (!opaque && !media.disableAnimations)
            IgnorePointer(
              child: AnimatedBuilder(
                animation: _sheen,
                builder: (context, _) => CustomPaint(
                  painter: _SheenPainter(_sheen.value, radius),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          // 5) 1px 玻璃棱边：上亮下暗，这是「玻璃感」最关键的细节
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: Colors.white.withOpacity(opaque ? .5 : .30),
                  width: 0.9,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withOpacity(.10),
                      Colors.transparent,
                      Colors.black.withOpacity(.16),
                    ],
                    stops: const [0, .45, 1],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 提高饱和度的颜色矩阵（玻璃会把下面的颜色「看得更浓」）
  static List<double> _saturate(double s) {
    const lr = .2126, lg = .7152, lb = .0722;
    return <double>[
      lr * (1 - s) + s, lg * (1 - s), lb * (1 - s), 0, 0, //
      lr * (1 - s), lg * (1 - s) + s, lb * (1 - s), 0, 0, //
      lr * (1 - s), lg * (1 - s), lb * (1 - s) + s, 0, 0, //
      0, 0, 0, 1, 0, //
    ];
  }
}

/// 边沿再加一层模糊，做出透镜的「弯折」边。
class _EdgeLens extends StatelessWidget {
  const _EdgeLens();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => const RadialGradient(
          radius: .92,
          colors: [Colors.transparent, Colors.white],
          stops: [.78, 1],
        ).createShader(rect),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 34, sigmaY: 34),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}

/// 顶部弧形亮边 + 跟随触摸的镜面点。
class _SpecularOverlay extends StatelessWidget {
  const _SpecularOverlay({this.specular});

  final Offset? specular;

  @override
  Widget build(BuildContext context) {
    final point = specular;
    return Stack(
      fit: StackFit.expand,
      children: [
        // 顶部光带：真实玻璃在光源下方会有一条亮弧
        Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            heightFactor: .55,
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withOpacity(.22),
                    Colors.white.withOpacity(0),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (point != null)
          LayoutBuilder(
            builder: (context, box) => Stack(
              children: [
                Positioned(
                  left: point.dx * box.maxWidth - 46,
                  top: point.dy * box.maxHeight - 46,
                  child: Container(
                    width: 92,
                    height: 92,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withOpacity(.30),
                          Colors.white.withOpacity(0),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// 极慢的斜向光泽扫过，让玻璃显得「有厚度」。
class _SheenPainter extends CustomPainter {
  _SheenPainter(this.t, this.radius);

  final double t;
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final x = (t * 1.4 - .2) * size.width;
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withOpacity(0),
          Colors.white.withOpacity(.055),
          Colors.white.withOpacity(0),
        ],
        stops: const [.35, .5, .65],
      ).createShader(
          Rect.fromLTWH(x - size.height, 0, size.height * 2, size.height));
    canvas.save();
    canvas.clipRRect(radius.toRRect(Offset.zero & size));
    canvas.drawRect(Offset.zero & size, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SheenPainter old) => old.t != t;
}

/// 选中态「液滴」：移动时会先被拉长再回弹，这是 Liquid Glass 的流变。
class LiquidGlassDroplet extends StatelessWidget {
  const LiquidGlassDroplet({
    super.key,
    required this.width,
    required this.height,
    required this.stretch,
  });

  final double width;
  final double height;

  /// 0 = 静止，1 = 移动中最长
  final double stretch;

  @override
  Widget build(BuildContext context) {
    final w = width * (1 + .16 * stretch);
    return Center(
      child: Container(
        width: w,
        height: height * (1 - .06 * stretch),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(height),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x3DFFFFFF), Color(0x1AFFFFFF)],
          ),
          border: Border.all(color: const Color(0x4DFFFFFF), width: .8),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(.10),
              blurRadius: 8 + 6 * stretch,
              spreadRadius: 0,
            ),
          ],
        ),
      ),
    );
  }
}
