import 'package:flutter/material.dart';
import 'package:kyant_glass/kyant_glass.dart';

import 'refractive_glass.dart';
import '../state/ui_style.dart';

/// 液态玻璃（Liquid Glass）在 Flutter 里的统一实现。
///
/// 规矩来自 Apple HIG：
/// - `liquid-glass.md › Where the material belongs`：玻璃只出现在**浮动功能层**
///   （导航栏、工具条、弹层、菜单），内容层用标准材质。卡片、列表行不要玻璃。
/// - `liquid-glass.md › Which variant`：视频这类色彩丰富的背景用 **clear** 变体，
///   并且按 HIG 的建议叠一层约 35% 的压暗层；文本多的面板用 regular 变体。
/// - `liquid-glass.md › Color on glass`：玻璃本身没有颜色，取背景色；文字保持单色，
///   品牌色只留给主操作和状态点。
/// - `liquid-glass.md › Accessibility states`：降低透明度要退不透明，增加对比度要更实的
///   描边，降低动态要关掉折射形变。
///
/// 实现分两层：
/// - [LiquidGlassBar]：底部导航栏这种「一条」的玻璃；
/// - [LiquidGlassSheet]：底部弹层 / 长按菜单这种「一块」的玻璃。
///
/// 两者都走 Kyant 的 shader 折射（圆角矩形透镜 + 色散 + 边缘高光），
/// 拿不到 shader 时自动退成不透明面板，不会像纯 shader 方案那样整块画没。
class LiquidGlassBar extends StatelessWidget {
  const LiquidGlassBar({
    super.key,
    required this.child,
    required this.height,
    this.backdrop,
    this.dim = true,
  });

  final Widget child;
  final double height;
  final KyantBackdrop? backdrop;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // HIG：Reduce Transparency / Increase Contrast 都必须有答案
    final reduceTransparency = media.disableAnimations || media.highContrast;
    final boost = media.highContrast;
    final radius = height / 2;

    if (reduceTransparency) {
      return _OpaqueSurface(
        radius: radius,
        borderAlpha: boost ? .55 : .32,
        child: SizedBox(height: height, child: child),
      );
    }

    return RefractiveGlass(
      radius: radius,
      // clear 变体：几乎不着色，靠背景本身
      tint: const Color(0x14FFFFFF),
      blur: 3,
      refractionHeight: 16,
      refractionAmount: 15,
      dispersion: .45,
      highlight: .6,
      backdrop: backdrop,
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            // HIG：亮背景下 clear 玻璃需要压暗层保证文字可读
            if (dim)
              const Positioned.fill(
                  child: ColoredBox(color: Color(0x40000000))),
            child,
          ],
        ),
      ),
    );
  }
}

/// 底部弹层 / 菜单用的玻璃面板。
class LiquidGlassSheet extends StatelessWidget {
  const LiquidGlassSheet({
    super.key,
    required this.child,
    this.radius = 28,
    this.backdrop,
  });

  final Widget child;
  final double radius;
  final KyantBackdrop? backdrop;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // 高对比度、降低动态，或用户选了「原版抖音」→ 实色面板
    final reduceTransparency = media.disableAnimations ||
        media.highContrast ||
        !UiStyleScope.of(context);
    if (reduceTransparency) {
      return _OpaqueSurface(
        radius: radius,
        borderAlpha: media.highContrast ? .55 : .28,
        child: child,
      );
    }
    return RefractiveGlass(
      radius: radius,
      // regular 变体：文本多，稍厚一点
      tint: const Color(0x2EFFFFFF),
      blur: 4,
      refractionHeight: 18,
      refractionAmount: 12,
      dispersion: .35,
      highlight: .5,
      backdrop: backdrop,
      child: child,
    );
  }
}

/// 不透明兜底：和玻璃同形状、同描边，只是不再透。
class _OpaqueSurface extends StatelessWidget {
  const _OpaqueSurface({
    required this.child,
    required this.radius,
    required this.borderAlpha,
  });

  final Widget child;
  final double radius;
  final double borderAlpha;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xFF1B1B1E),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: Colors.white.withOpacity(borderAlpha),
          width: 1,
        ),
      ),
      child: child,
    );
  }
}
