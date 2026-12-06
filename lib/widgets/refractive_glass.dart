import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:kyant_glass/kyant_glass.dart';

/// 是否允许实时折射（截背景纹理喂给 shader）。
///
/// 关掉的原因不是审美，是内存：`KyantBackdropSource` 每次都把**整屏**内容
/// 画到一张离屏纹理里交给 shader。视频在播时背景每帧都在变，如果跟着每帧
/// 重新捕获，等于每帧多分配/上传一整屏 RGBA（1080×2340 约 10MB，
/// 叠加 GPU 双缓冲就是 20MB+/帧），手机的 LMK 会直接把整进程杀掉，
/// 表现就是「刷一会儿 App 和后台应用一起退出」。
///
/// 所以默认只做**一次性**捕获：底栏的玻璃用的是进入页面那一刻的背景，
/// 静态内容（设置页、面板、预览卡）看起来完全正确；视频页的玻璃会停留在
/// 首帧的折射上，视觉上仍然是有厚度的玻璃，但不会每帧重采样。
///
/// 需要真·逐帧折射时，把它改成 true 并且**只在没有视频播放的页面**使用。
const bool kAllowRealtimeRefraction = false;

/// 设备与开关都满足时，才走真正的折射 shader。
bool get glassRefractionAvailable =>
    kAllowRealtimeRefraction && KyantGlass.supportsLiveRefraction;

/// 全 App 共享的一块「真实折射」玻璃源。
///
/// Kyant Glass 的做法是：先把背景那一层截成纹理，再用 shader 做圆角矩形折射、
/// 色散和边缘高光。它必须知道「哪一层是背景」，所以这里在根节点包一层
/// `KyantBackdropSource`，任何浮在上面的面板只要拿这个 controller 就能折射真实内容。
class GlassBackdropHost extends StatefulWidget {
  const GlassBackdropHost({
    super.key,
    required this.controller,
    required this.child,
    this.refresh,
  });

  final KyantBackdropController controller;
  final Widget child;

  /// 背景变化时的重采样通知。
  ///
  /// 只有在 [kAllowRealtimeRefraction] 打开时才会真正转发给底层；
  /// 默认丢弃，避免调用方无意中把整屏纹理重采接到视频帧上（那是崩溃根因）。
  final Listenable? refresh;

  @override
  State<GlassBackdropHost> createState() => _GlassBackdropHostState();
}

class _GlassBackdropHostState extends State<GlassBackdropHost> {
  @override
  Widget build(BuildContext context) {
    final repaint = kAllowRealtimeRefraction ? widget.refresh : null;
    assert(
      repaint == null || !kIsWeb,
      '实时重采在移动端代价极高，确认没有视频在同一屏再打开',
    );
    return KyantBackdropSource(
      controller: widget.controller,
      repaint: repaint,
      child: widget.child,
    );
  }
}

/// 一层折射玻璃面板。
///
/// [backdrop] 传根节点那块 controller；不传时可以继承祖先的 KyantBackdropScope。
/// 设备不支持 shader filter、或实时折射被关掉时，退回「模糊 + 半透明实色」，
/// 保证任何机型上都画得出来，而不是整块消失。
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
    final padded = Padding(
      padding: padding ?? EdgeInsets.zero,
      child: child,
    );

    if (!glassRefractionAvailable) {
      return _FrostedFallback(radius: radius, tint: tint, child: padded);
    }
    return KyantGlass(
      radius: radius,
      tint: tint,
      blur: blur,
      refractionHeight: refractionHeight,
      refractionAmount: refractionAmount,
      dispersion: dispersion,
      highlight: highlight,
      backdrop: backdrop ?? KyantBackdropScope.maybeOf(context),
      child: padded,
    );
  }
}

/// 降级材质：真实高斯模糊 + 半透明填充 + 内亮边，和折射版视觉同一套语言。
class _FrostedFallback extends StatelessWidget {
  const _FrostedFallback({
    required this.child,
    required this.radius,
    required this.tint,
  });

  final Widget child;
  final double radius;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final opaque = media.disableAnimations || media.highContrast;
    final shape = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: shape,
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          if (!opaque)
            Positioned.fill(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: const ColoredBox(color: Color(0x14FFFFFF)),
              ),
            ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: shape,
                color: opaque
                    ? const Color(0xF01A1A1E)
                    : Color.alphaBlend(tint, const Color(0x1A000000)),
                border: Border.all(
                  color: Colors.white.withOpacity(opaque ? .45 : .30),
                  width: .9,
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
