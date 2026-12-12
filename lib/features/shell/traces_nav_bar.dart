import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../state/ui_style.dart';
import '../../widgets/app_icon.dart';

/// 视频上的浮动导航：四个文字入口 + 独立发布按钮。
///
/// 全部交给 `liquid_glass_widgets`，自己不再实现拖动：
/// - 四个 tab 用库的 [GlassTabBar]：拖动指示器、果冻形变、速度吸附都是它内部做的；
/// - 外层 [AdaptiveLiquidGlassLayer] 提供背景与降级链；
/// - 发布按钮用 [GlassButton]（同一个库的按钮组件，自带按压形变）。
class TracesNavBar extends StatelessWidget {
  const TracesNavBar({
    super.key,
    required this.index,
    required this.unread,
    required this.onTap,
  });

  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  static const _slots = [0, 1, 3, 4];

  /// 果冻感的反馈：系统 click 音 + 轻震动。系统音比自带音频省事也更稳。
  static Future<void> _jellyFeedback() async {
    await SystemSound.play(SystemSoundType.click);
    HapticFeedback.selectionClick();
  }

  int get _tabIndex {
    final i = _slots.indexOf(index);
    return i < 0 ? 0 : i;
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final height = (mq.textScaler.scale(15) + 34).clamp(54.0, 84.0);
    // 高对比度 或 用户选了「原版抖音」→ 走实色版本
    final opaque = mq.highContrast || !UiStyleScope.of(context);

    if (opaque) {
      // 高对比度：库的玻璃会伤可读性，直接给实色
      return Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, mq.padding.bottom + 8),
        child: Row(
          children: [
            Expanded(
                child:
                    _OpaqueBar(index: _tabIndex, unread: unread, onTap: onTap)),
            const SizedBox(width: 10),
            _OpaquePlus(onTap: () => onTap(2)),
          ],
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(12, 0, 12, mq.padding.bottom + 8),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Row(
            children: [
              Expanded(
                child: GlassTabBar(
                  tabs: [
                    for (var i = 0; i < _slots.length; i++)
                      GlassTab(
                        label: ['首页', '朋友', '消息', '我'][i],
                        semanticLabel: _slots[i] == 3 && unread > 0
                            ? '消息，$unread 条未读'
                            : null,
                      ),
                  ],
                  selectedIndex: _tabIndex,
                  onTabSelected: (i) {
                    _jellyFeedback();
                    onTap(_slots[i]);
                  },
                  height: height,
                  labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                  // 用主题字体再补字号/字重，别把应用字体覆盖掉（否则中文会掉成方块）
                  selectedLabelStyle:
                      Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    shadows: const [
                      Shadow(color: Color(0x99000000), blurRadius: 6),
                    ],
                  ),
                  unselectedLabelStyle:
                      Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xB3FFFFFF),
                    shadows: const [
                      Shadow(color: Color(0x99000000), blurRadius: 6),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(height / 2),
                  indicatorBorderRadius: BorderRadius.circular(height / 2),
                  indicatorColor: Colors.white.withOpacity(.16),
                  indicatorSettings: const LiquidGlassSettings(
                    glassColor: Color(0x24FFFFFF),
                    blur: 8,
                    thickness: 14,
                    refractiveIndex: 1.4,
                    lightIntensity: 1.0,
                    saturation: 1.4,
                  ),
                  settings: const LiquidGlassSettings(
                    // 更透：几乎不着色，靠背景折射出形状
                    glassColor: Color(0x0AFFFFFF),
                    blur: 6,
                    thickness: 22,
                    refractiveIndex: 1.55,
                    chromaticAberration: .12,
                    lightIntensity: 1.6,
                    saturation: 1.8,
                  ),
                  useOwnLayer: true,
                  quality: GlassQuality.standard,
                ),
              ),
              const SizedBox(width: 10),
              GlassButton.custom(
                label: '发布作品',
                width: height,
                height: height,
                shape: LiquidRoundedSuperellipse(borderRadius: height / 2),
                child: Container(
                  width: 26,
                  height: 22,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white, width: 1.6),
                  ),
                  child: const Center(
                    child: AppIcon(AppIcons.add, size: 16, color: Colors.white),
                  ),
                ),
                useOwnLayer: true,
                quality: GlassQuality.standard,
                settings: const LiquidGlassSettings(
                  glassColor: Color(0x0AFFFFFF),
                  blur: 6,
                  thickness: 22,
                  refractiveIndex: 1.55,
                  chromaticAberration: .12,
                  lightIntensity: 1.6,
                  saturation: 1.8,
                ),
                onTap: () {
                  _jellyFeedback();
                  onTap(2);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 高对比度时的实色版本：同样的文字与命中区，只是不透。
class _OpaqueBar extends StatelessWidget {
  const _OpaqueBar({
    required this.index,
    required this.unread,
    required this.onTap,
  });

  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    const labels = ['首页', '朋友', '消息', '我'];
    const slots = [0, 1, 3, 4];
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E22),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: index == i,
                label: labels[i],
                child: InkWell(
                  borderRadius: BorderRadius.circular(28),
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onTap(slots[i]);
                  },
                  child: Center(
                    child: Text(
                      labels[i],
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.white,
                        fontWeight:
                            index == i ? FontWeight.w700 : FontWeight.w500,
                      ),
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

class _OpaquePlus extends StatelessWidget {
  const _OpaquePlus({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '发布作品',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E22),
            borderRadius: BorderRadius.circular(28),
          ),
          child: const Center(
            child: AppIcon(AppIcons.add, size: 22, color: Colors.white),
          ),
        ),
      ),
    );
  }
}
