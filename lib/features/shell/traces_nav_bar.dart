import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
// 库的物理工具没有导出到主入口，这里按路径引用
import 'package:liquid_glass_widgets/utils/draggable_indicator_physics.dart';

import '../../widgets/app_icon.dart';

/// 视频上的浮动导航：四个文字入口 + 独立发布按钮。
///
/// 这里**完整使用** vendored 的 `liquid_glass_widgets`：
/// - 整层用 [AdaptiveLiquidGlassLayer] 提供背景与降级链；
/// - 底栏和按钮是 [LiquidGlass.grouped] 形状，用 [LiquidGlassBlendGroup]
///   让它们靠近时自动融合（这就是 iOS 26 的「液态」来源）；
/// - 拖动用库自带的 [DraggableIndicatorPhysics]：橡皮筋阻尼 + 速度吸附 +
///   果冻形变，而不是自己写 AnimatedPositioned 的线性位移。
class TracesNavBar extends StatefulWidget {
  const TracesNavBar({
    super.key,
    required this.index,
    required this.unread,
    required this.onTap,
  });

  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  @override
  State<TracesNavBar> createState() => _TracesNavBarState();
}

class _TracesNavBarState extends State<TracesNavBar>
    with SingleTickerProviderStateMixin {
  static const _slots = [0, 1, 3, 4];
  static const _labels = ['首页', '朋友', '消息', '我'];

  late final AnimationController _settle = AnimationController.unbounded(
    vsync: this,
    value: widget.index.toDouble(),
  );
  double _dragFraction = 0;
  bool _dragging = false;
  int _hover = 0;

  @override
  void didUpdateWidget(covariant TracesNavBar old) {
    super.didUpdateWidget(old);
    if (!_dragging && old.index != widget.index) {
      _animateTo(_slotIndex(widget.index));
    }
  }

  int _slotIndex(int slot) {
    final i = _slots.indexOf(slot);
    return i < 0 ? 0 : i;
  }

  Future<void> _animateTo(int index) async {
    if (MediaQuery.of(context).disableAnimations) {
      _settle.value = index.toDouble();
      return;
    }
    // 速度驱动吸附：库里的 computeTargetIndex 决定落点，这里补弹簧收尾
    await _settle.animateTo(
      index.toDouble(),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
    );
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  void _beginDrag(Offset local, double width) {
    setState(() {
      _dragging = true;
      _dragFraction = width <= 0 ? 0 : (local.dx / width).clamp(0.0, 1.0);
      _hover = _nearest(_dragFraction);
    });
    HapticFeedback.selectionClick();
  }

  /// 手指落在哪一格：按格中心就近判定，最后一格不会因为 floor 落空
  int _nearest(double fraction) {
    final scaled = fraction * _slots.length;
    return scaled.floor().clamp(0, _slots.length - 1);
  }

  void _updateDrag(Offset local, double width) {
    if (width <= 0) return;
    final raw = (local.dx / width).clamp(0.0, 1.0);
    // 橡皮筋：越过两端时用库的阻尼算法，手感才不像硬贴边
    // 归一化到 0..1 后做橡皮筋；两端才阻尼，中间线性跟手
    final resisted = DraggableIndicatorPhysics.applyRubberBandResistance(raw);
    final next = resisted.clamp(0.0, 1.0);
    final hover = _nearest(next);
    if (hover != _hover) HapticFeedback.selectionClick();
    setState(() {
      _dragFraction = next;
      _hover = hover;
    });
  }

  void _endDrag(double velocityX, double width) {
    if (width <= 0) return;
    // 落点以手指实际停在的那一格为准；只有明显甩动才跨格，
    // 这样慢拖不会被速度算法甩到隔壁，手感才跟手。
    var target = _hover;
    if (velocityX > 700 && target < _slots.length - 1) target += 1;
    if (velocityX < -700 && target > 0) target -= 1;
    setState(() => _dragging = false);
    _animateTo(target);
    if (_slots[target] != widget.index) widget.onTap(_slots[target]);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final height = (mq.textScaler.scale(15) + 34).clamp(54.0, 84.0);
    final opaque = mq.highContrast;

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, mq.padding.bottom + 8),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: AdaptiveLiquidGlassLayer(
            quality: GlassQuality.standard,
            shape: LiquidRoundedSuperellipse(borderRadius: height / 2),
            settings: const LiquidGlassSettings(
              glassColor: Color(0x12FFFFFF),
              blur: 10,
              thickness: 16,
              refractiveIndex: 1.45,
              lightIntensity: .95,
              saturation: 1.6,
            ),
            child: LiquidGlassBlendGroup(
              blend: 14,
              child: SizedBox(
                height: height,
                child: Row(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, c) => _buildBar(
                          context,
                          c.maxWidth,
                          height,
                          opaque,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildPublish(context, height, opaque),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBar(
    BuildContext context,
    double width,
    double height,
    bool opaque,
  ) {
    final slotWidth = width / _slots.length;
    final active = _dragging ? _hover : _slotIndex(widget.index);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (d) => _beginDrag(d.localPosition, width),
      onLongPressMoveUpdate: (d) => _updateDrag(d.localPosition, width),
      onLongPressEnd: (d) => _endDrag(d.velocity.pixelsPerSecond.dx, width),
      onLongPressCancel: () => setState(() => _dragging = false),
      child: _GlassSurface(
        radius: height / 2,
        height: height,
        opaque: opaque,
        child: Stack(
          children: [
            // 选中块跟着手指走；松手由弹簧收尾
            AnimatedBuilder(
              animation: _settle,
              builder: (context, _) {
                final pos = _dragging ? active.toDouble() : _settle.value;
                return Positioned(
                  left: pos * slotWidth + 3,
                  width: slotWidth - 6,
                  top: 3,
                  bottom: 3,
                  child: _SelectionPill(
                    radius: height / 2,
                    // 拖动时轻微拉长，模拟液态被推着走
                    stretch: _dragging ? .18 : 0,
                  ),
                );
              },
            ),
            Row(
              children: [
                for (var i = 0; i < _slots.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: active == i,
                      label: _labels[i],
                      child: InkWell(
                        borderRadius: BorderRadius.circular(height / 2),
                        splashColor: Colors.transparent,
                        highlightColor: Colors.white.withOpacity(.06),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          _animateTo(i);
                          widget.onTap(_slots[i]);
                        },
                        child: SizedBox(
                          height: height,
                          child: Center(
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Text(
                                  _labels[i],
                                  maxLines: 1,
                                  style: TextStyle(
                                    fontSize: 15,
                                    letterSpacing: .2,
                                    fontWeight: active == i
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: Colors.white,
                                    shadows: const [
                                      Shadow(
                                          color: Color(0x99000000),
                                          blurRadius: 6),
                                    ],
                                  ),
                                ),
                                if (i == 2 && widget.unread > 0)
                                  Positioned(
                                    right: -10,
                                    top: -4,
                                    child: Semantics(
                                      label: '${widget.unread} 条未读消息',
                                      container: true,
                                      child: const DecoratedBox(
                                        decoration: BoxDecoration(
                                            color: Color(0xFFFE2C55),
                                            shape: BoxShape.circle),
                                        child: SizedBox(width: 7, height: 7),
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
  }

  Widget _buildPublish(BuildContext context, double height, bool opaque) {
    return Semantics(
      button: true,
      label: '发布作品',
      child: _GlassSurface(
        radius: height / 2,
        height: height,
        opaque: opaque,
        child: InkWell(
          customBorder: const CircleBorder(),
          splashColor: Colors.transparent,
          onTap: () {
            HapticFeedback.selectionClick();
            widget.onTap(2);
          },
          child: SizedBox(
            width: height,
            height: height,
            child: Center(
              child: Container(
                width: 28,
                height: 24,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: Colors.white, width: 1.6),
                ),
                child: const Center(
                  child: AppIcon(AppIcons.add, size: 18, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 一块玻璃。走库的 grouped 形状，才能和相邻形状融合。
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
    if (opaque) {
      return ClipRRect(
        borderRadius: r,
        child: ColoredBox(color: const Color(0xFF1E1E22), child: child),
      );
    }
    return LiquidGlass.grouped(
      shape: LiquidRoundedSuperellipse(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: height,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            child,
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: r,
                  border: Border.all(
                      color: Colors.white.withOpacity(.34), width: .8),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.white.withOpacity(.14),
                      Colors.transparent,
                      Colors.black.withOpacity(.10),
                    ],
                    stops: const [0, .5, 1],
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

class _SelectionPill extends StatelessWidget {
  const _SelectionPill({required this.radius, this.stretch = 0});

  final double radius;
  final double stretch;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scaleX: 1 + stretch,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x47FFFFFF), Color(0x1FFFFFFF)],
          ),
          border: Border.all(color: const Color(0x66FFFFFF), width: .8),
          boxShadow: const [BoxShadow(color: Color(0x1FFFFFFF), blurRadius: 8)],
        ),
      ),
    );
  }
}
