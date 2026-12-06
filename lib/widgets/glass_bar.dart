import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// 液态玻璃底栏材质。
///
/// 用真实的背景采样（BackdropFilter）+ 边缘光，不依赖第三方 shader 管线，
/// 因此任何设备上都能画出来；这也是上一版底栏整体消失的根因——
/// 玻璃库要求祖先层捕获背景，拿不到就把整个子树画没了。
class GlassPill extends StatelessWidget {
  const GlassPill({
    super.key,
    required this.child,
    required this.height,
    this.tint,
    this.blur = 26,
    this.borderRadius,
  });

  final Widget child;
  final double height;

  /// 品牌色玻璃（发布按钮）；为 null 时是中性玻璃
  final Color? tint;
  final double blur;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // 降低透明度 / 高对比度：不靠玻璃保证可读性，直接实色
    final opaque = media.disableAnimations || media.highContrast;
    final radius = borderRadius ?? BorderRadius.circular(height / 2);
    final base = tint;

    // 内容层：淡淡的白色渐变之上压一层暗纱，亮画面里白字也读得清
    final surface = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: base == null
              ? const [Color(0x1FFFFFFF), Color(0x0AFFFFFF)]
              : [
                  Color.alphaBlend(Colors.white.withOpacity(.26), base),
                  Color.alphaBlend(Colors.black.withOpacity(.08), base),
                ],
        ),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: const Color(0x1A000000),
        ),
        child: child,
      ),
    );

    return SizedBox(
      height: height,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (!opaque)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: radius,
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
                  child: const ColoredBox(color: Color(0x0FFFFFFF)),
                ),
              ),
            ),
          if (opaque)
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  color: base == null
                      ? const Color(0xF018181C)
                      : Color.alphaBlend(Colors.black.withOpacity(.16), base),
                ),
              ),
            ),
          surface,
          // 内亮边 + 上缘高光：玻璃「有厚度」的关键一圈
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: Colors.white.withOpacity(opaque ? .45 : .32),
                  width: .9,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withOpacity(.12),
                      Colors.transparent,
                      Colors.black.withOpacity(.12),
                    ],
                    stops: const [0, .52, 1],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
