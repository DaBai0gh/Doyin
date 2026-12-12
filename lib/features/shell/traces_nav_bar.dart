import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../widgets/app_icon.dart';

/// 视频上方的浮动导航：四个文字入口和独立的发布按钮。
class TracesNavBar extends StatefulWidget {
  const TracesNavBar(
      {super.key,
      required this.index,
      required this.unread,
      required this.onTap});
  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  @override
  State<TracesNavBar> createState() => _TracesNavBarState();
}

class _TracesNavBarState extends State<TracesNavBar> {
  static const _slots = [0, 1, 3, 4];
  static const _labels = ['首页', '朋友', '消息', '我'];
  int? _preview;

  void _updatePreview(double x, double width) {
    if (width <= 0) return;
    final index = (x / (width / 4)).floor().clamp(0, 3);
    if (_preview != _slots[index]) {
      HapticFeedback.selectionClick();
      setState(() => _preview = _slots[index]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final height = (mq.textScaler.scale(15) + 36).clamp(56.0, 88.0);
    final active = _slots.indexOf(_preview ?? widget.index).clamp(0, 3);
    final opaque = mq.highContrast;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, mq.padding.bottom + 10),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Row(children: [
            Expanded(child: LayoutBuilder(builder: (context, constraints) {
              final slotWidth = constraints.maxWidth / 4;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onLongPressStart: (d) =>
                    _updatePreview(d.localPosition.dx, constraints.maxWidth),
                onLongPressMoveUpdate: (d) =>
                    _updatePreview(d.localPosition.dx, constraints.maxWidth),
                onLongPressCancel: () => setState(() => _preview = null),
                onLongPressEnd: (_) {
                  final target = _preview;
                  setState(() => _preview = null);
                  if (target != null) widget.onTap(target);
                },
                child: _GlassSurface(
                  height: height,
                  radius: height / 2,
                  opaque: opaque,
                  child: Stack(children: [
                    AnimatedPositioned(
                      duration: mq.disableAnimations
                          ? Duration.zero
                          : const Duration(milliseconds: 150),
                      curve: Curves.easeOutCubic,
                      left: active * slotWidth + 3,
                      width: slotWidth - 6,
                      top: 3,
                      bottom: 3,
                      child: DecoratedBox(
                          decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(height / 2),
                        color: Colors.white.withOpacity(.20),
                        border: Border.all(
                            color: Colors.white.withOpacity(.36), width: .8),
                      )),
                    ),
                    Row(children: [
                      for (var i = 0; i < 4; i++)
                        Expanded(
                          child: Semantics(
                            button: true,
                            selected: active == i,
                            label: _labels[i],
                            child: InkWell(
                              borderRadius: BorderRadius.circular(height / 2),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                widget.onTap(_slots[i]);
                              },
                              child: SizedBox(
                                  height: height,
                                  child: Center(
                                      child: Stack(
                                          clipBehavior: Clip.none,
                                          children: [
                                        Text(_labels[i],
                                            maxLines: 1,
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: active == i
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                              color: Colors.white,
                                              shadows: const [
                                                Shadow(
                                                    color: Colors.black87,
                                                    blurRadius: 5)
                                              ],
                                            )),
                                        if (i == 2 && widget.unread > 0)
                                          Positioned(
                                            right: -10,
                                            top: -4,
                                            child: Semantics(
                                                label: '${widget.unread} 条未读消息',
                                                container: true,
                                                child: const DecoratedBox(
                                                    decoration: BoxDecoration(
                                                        color:
                                                            Color(0xFFFE2C55),
                                                        shape: BoxShape.circle),
                                                    child: SizedBox(
                                                        width: 7, height: 7))),
                                          ),
                                      ]))),
                            ),
                          ),
                        )
                    ]),
                  ]),
                ),
              );
            })),
            const SizedBox(width: 10),
            Semantics(
                button: true,
                label: '发布作品',
                child: _GlassSurface(
                  height: height,
                  radius: height / 2,
                  opaque: opaque,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () {
                      HapticFeedback.selectionClick();
                      widget.onTap(2);
                    },
                    child: SizedBox(
                        width: height,
                        height: height,
                        child: Center(
                            child: Container(
                          width: 29,
                          height: 25,
                          decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(7),
                              border:
                                  Border.all(color: Colors.white, width: 1.7)),
                          child: const Center(
                              child: AppIcon(AppIcons.add,
                                  size: 20, color: Colors.white)),
                        ))),
                  ),
                )),
          ]),
        ),
      ),
    );
  }
}

/// 使用指定库的轻量玻璃材质；高对比度时提供可读的实色备选。
class _GlassSurface extends StatelessWidget {
  const _GlassSurface(
      {required this.child,
      required this.height,
      required this.radius,
      required this.opaque});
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
          child: ColoredBox(color: const Color(0xFF242428), child: child));
    }
    return ClipRRect(
      borderRadius: r,
      child: GlassContainer(
        useOwnLayer: true,
        quality: GlassQuality.standard,
        shape: LiquidRoundedSuperellipse(borderRadius: radius),
        settings: const LiquidGlassSettings(
          glassColor: Color(0x331E222A),
          blur: 12,
          thickness: 24,
          refractiveIndex: 1.35,
          lightIntensity: .8,
          saturation: 1.3,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0x59000000),
            borderRadius: r,
            border: Border.all(color: const Color(0x66FFFFFF), width: .8),
          ),
          child: child,
        ),
      ),
    );
  }
}
