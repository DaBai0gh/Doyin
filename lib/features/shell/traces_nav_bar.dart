import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import '../../core/theme/navigation_metrics.dart';
import '../../widgets/app_icon.dart';

/// 底部导航：整条玻璃胶囊 + 右侧独立圆角方形「发布」按钮。
///
/// 视觉规格（对照参考图）：
/// - 玻璃条：高 56、圆角 28、左右 12 边距，模糊 28、白色渐变 12%→5%、
///   内亮边 0.9px、上缘高光，底部留 10 的额外底部空间；
/// - 四个 tab 只用文字，选中态是一块「正好等于格子」的亮玻璃；
/// - 发布按钮：56×56 圆角方形（radius 18），同材质玻璃，中间一个加号。
///
/// 无障碍：
/// - 每个 tab 有 Semantics(label/selected/button)，朗读顺序左到右；
/// - 降低透明度 / 高对比度时退回实色（HIG）；
/// - 命中区每格 ≥ 56 高，发布按钮 56×56，满足 44pt 下限。
class TracesNavBar extends StatefulWidget {
  const TracesNavBar({
    super.key,
    required this.index,
    required this.unread,
    required this.onTap,
    this.labels = const ['首页', '朋友', '消息', '我'],
    this.slots = const [0, 1, 3, 4],
  });

  final int index;
  final int unread;
  final ValueChanged<int> onTap;
  final List<String> labels;
  final List<int> slots;

  @override
  State<TracesNavBar> createState() => _TracesNavBarState();
}

class _TracesNavBarState extends State<TracesNavBar> {
  int? _preview;

  void _dragTo(double dx, double width) {
    if (width <= 0) return;
    final slotIndex = (dx / (width / widget.labels.length))
        .floor()
        .clamp(0, widget.labels.length - 1);
    final target = widget.slots[slotIndex];
    if (_preview == target) return;
    setState(() => _preview = target);
  }

  void _endDrag() {
    final next = _preview;
    setState(() => _preview = null);
    if (next != null) widget.onTap(next);
  }

  @override
  Widget build(BuildContext context) {
    final height = NavigationMetrics.barHeight(context);
    final activeSlot = widget.slots.indexOf(_preview ?? widget.index);
    final media = MediaQuery.of(context);
    final opaque = media.disableAnimations || media.highContrast;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          12, 0, 12, NavigationMetrics.safeBottom(context) + 8),
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                final slotWidth = box.maxWidth / widget.labels.length;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPressStart: (d) =>
                      _dragTo(d.localPosition.dx, box.maxWidth),
                  onLongPressMoveUpdate: (d) =>
                      _dragTo(d.localPosition.dx, box.maxWidth),
                  onLongPressCancel: () => setState(() => _preview = null),
                  onLongPressEnd: (_) => _endDrag(),
                  child: _GlassSurface(
                    height: height,
                    opaque: opaque,
                    radius: height / 2,
                    child: Stack(
                      children: [
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 160),
                          curve: Curves.easeOutCubic,
                          left: activeSlot * slotWidth + 4,
                          width: slotWidth - 8,
                          top: 4,
                          bottom: 4,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: Colors.white.withOpacity(.16),
                              border: Border.all(
                                color: Colors.white.withOpacity(.34),
                                width: .9,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var i = 0; i < widget.labels.length; i++)
                              Expanded(
                                child: Semantics(
                                  button: true,
                                  selected: activeSlot == i,
                                  label: widget.labels[i],
                                  child: _Pressable(
                                    onTap: () => widget.onTap(widget.slots[i]),
                                    child: SizedBox(
                                      height: height,
                                      child: Center(
                                        child: Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                            Text(
                                              widget.labels[i],
                                              style: TextStyle(
                                                fontSize: 14,
                                                letterSpacing: .2,
                                                color: Colors.white,
                                                fontWeight: activeSlot == i
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                shadows: const [
                                                  Shadow(
                                                      blurRadius: 6,
                                                      color: Color(0x80000000)),
                                                ],
                                              ),
                                            ),
                                            if (widget.slots[i] == 3 &&
                                                widget.unread > 0)
                                              Positioned(
                                                top: -4,
                                                right: -9,
                                                child: Semantics(
                                                  label:
                                                      '${widget.unread}条未读消息',
                                                  child: Container(
                                                    width: 7,
                                                    height: 7,
                                                    decoration:
                                                        const BoxDecoration(
                                                      color: Color(0xFFFE2C55),
                                                      shape: BoxShape.circle,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Semantics(
            button: true,
            label: '发布作品',
            child: _GlassSurface(
              height: height,
              opaque: opaque,
              radius: 18,
              child: _Pressable(
                onTap: () => widget.onTap(2),
                child: SizedBox(
                  width: height,
                  height: height,
                  child: const Center(
                    child: AppIcon(AppIcons.dy_plus, size: 26),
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

/// 一块玻璃。降透明度/高对比度时自动退成实色。
class _GlassSurface extends StatelessWidget {
  const _GlassSurface({
    required this.child,
    required this.height,
    required this.radius,
    required this.opaque,
  });

  final Widget child;
  final double height;
  final double radius;
  final bool opaque;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius);
    return SizedBox(
      height: height,
      child: ClipRRect(
        borderRadius: r,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (!opaque)
              Positioned.fill(
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                  child: const SizedBox.expand(),
                ),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: r,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: opaque
                        ? const [Color(0xF01A1A1E), Color(0xF01A1A1E)]
                        : const [Color(0x2EFFFFFF), Color(0x14FFFFFF)],
                  ),
                ),
              ),
            ),
            // 压暗一层，保证亮画面里白字可读（HIG：clear 变体需要压暗层）
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: r,
                  color: const Color(0x38000000),
                ),
              ),
            ),
            child,
            // 内亮边 + 上缘高光
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: r,
                  border: Border.all(
                    color: Colors.white.withOpacity(opaque ? .45 : .30),
                    width: .9,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: r,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withOpacity(.12),
                        Colors.transparent,
                        Colors.black.withOpacity(.12),
                      ],
                      stops: const [0, .5, 1],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 抖音式按压：按下缩到 .94 + 轻震动，松手回弹，无水波纹。
class _Pressable extends StatefulWidget {
  const _Pressable({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        HapticFeedback.selectionClick();
        setState(() => _down = true);
      },
      onTapCancel: () => setState(() => _down = false),
      onTapUp: (_) => setState(() => _down = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down && !reduce ? .94 : 1,
        duration: Duration(milliseconds: _down ? 70 : 180),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}
