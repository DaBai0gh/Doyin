import 'package:flutter/material.dart';
import 'package:kyant_glass/kyant_glass.dart';

/// 全 App 共享的一块「真实折射」玻璃源。
///
/// Kyant Glass 的做法是：先把背景那一层截成纹理，再用 shader 做圆角矩形折射、
/// 色散和边缘高光。它必须知道「哪一层是背景」，所以这里在根节点包一层
/// `KyantBackdropSource`，任何浮在上面的面板只要拿这个 controller 就能折射真实内容。
///
/// 视频画面每一帧都在变，用低频率的节拍（默认 12fps）去刷新纹理：
/// 肉眼几乎看不出延迟，又不会像逐帧那样把 GPU 吃满。
/// 把内容包成玻璃可采样的背景层。
class GlassBackdropHost extends StatefulWidget {
  const GlassBackdropHost({
    super.key,
    required this.controller,
    required this.child,
    this.refresh,
  });

  final KyantBackdropController controller;
  final Widget child;

  /// 背景在变化时通知（例如视频在播），传 null 表示静态内容
  final Listenable? refresh;

  @override
  State<GlassBackdropHost> createState() => _GlassBackdropHostState();
}

class _GlassBackdropHostState extends State<GlassBackdropHost> {
  @override
  Widget build(BuildContext context) {
    return KyantBackdropSource(
      controller: widget.controller,
      repaint: widget.refresh,
      child: widget.child,
    );
  }
}

/// 一层真实折射的玻璃面板。
///
/// [backdrop] 传根节点那块 controller；没传就取最近的 scope。
class RefractiveGlass extends StatelessWidget {
  const RefractiveGlass({
    super.key,
    required this.child,
    this.radius = 28,
    this.tint = const Color(0x1FFFFFFF),
    this.blur = 3,
    this.refractionHeight = 18,
    this.refractionAmount = 12,
    this.dispersion = .4,
    this.highlight = .5,
    this.backdrop,
    this.padding,
  });

  final Widget child;
  final double radius;
  final Color tint;
  final double blur;
  final double refractionHeight;
  final double refractionAmount;
  final double dispersion;
  final double highlight;
  final KyantBackdrop? backdrop;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    // 设备不支持 shader filter 时退回普通模糊，不能整块画没
    final supported = KyantGlass.supportsLiveRefraction;
    if (!supported) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xE61B1B1E),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Padding(
            padding: padding ?? EdgeInsets.zero,
            child: child,
          ),
        ),
      );
    }
    return KyantGlass(
      radius: radius,
      tint: tint,
      blur: blur,
      refractionHeight: refractionHeight,
      refractionAmount: refractionAmount,
      dispersion: dispersion,
      highlight: highlight,
      backdrop: backdrop,
      child: Padding(
        padding: padding ?? EdgeInsets.zero,
        child: child,
      ),
    );
  }
}
