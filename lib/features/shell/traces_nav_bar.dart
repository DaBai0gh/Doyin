import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../widgets/app_icon.dart';

/// 抖音原版样式的底部导航。
///
/// 结构（照抖音原版）：
///   首页 | 朋友 | ＋ | 消息 | 我
/// - 整条贴底、占满宽度，不再做成悬浮胶囊；
/// - 四个 tab 是「图标 + 12 号文字」上下排列；
/// - 中间是**白色圆角方块 + 黑色加号**的发布按钮（抖音原版就是这个样子）；
/// - 选中态：图标和文字变纯白、图标轻微放大；未选中 62% 白；
/// - 顶部一条 0.5px 分隔线，背景用近黑半透明，不抢视频。
///
/// 无障碍：每格 56 高、整格可点；每个 tab 有 label/selected/button 语义；
/// 降低动效时不缩放。
class TracesNavBar extends StatelessWidget {
  const TracesNavBar({
    super.key,
    required this.index,
    required this.unread,
    required this.onTap,
  });

  /// 0 首页 / 1 朋友 / 3 消息 / 4 我；2 是中间的发布
  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  static const _items = <_NavItem>[
    _NavItem(0, '首页', AppIcons.dy_home),
    _NavItem(1, '朋友', AppIcons.dy_friends),
    _NavItem(3, '消息', AppIcons.dy_msg),
    _NavItem(4, '我', AppIcons.dy_me),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: const Color(0xF20A0A0C),
        border: Border(
          top: BorderSide(color: Colors.white.withOpacity(.08), width: .5),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottom > 0 ? bottom : 6),
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              _tab(context, _items[0]),
              _tab(context, _items[1]),
              _publish(context),
              _tab(context, _items[2]),
              _tab(context, _items[3]),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, _NavItem item) {
    final selected = index == item.slot;
    final reduce = MediaQuery.of(context).disableAnimations;
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: item.label,
        child: InkResponse(
          onTap: () {
            HapticFeedback.selectionClick();
            onTap(item.slot);
          },
          radius: 36,
          containedInkWell: false,
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          child: SizedBox(
            height: 56,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedScale(
                        scale: selected && !reduce ? 1.08 : 1,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        child: AppIcon(
                          item.icon,
                          size: 24,
                          color: selected
                              ? Colors.white
                              : Colors.white.withOpacity(.62),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        style: TextStyle(
                          fontSize: 11,
                          height: 1.1,
                          color: selected
                              ? Colors.white
                              : Colors.white.withOpacity(.62),
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
                if (item.slot == 3 && unread > 0)
                  Positioned(
                    top: 8,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Transform.translate(
                        offset: const Offset(12, 0),
                        child: Semantics(
                          label: '$unread 条未读消息',
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 16),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 4, vertical: 1),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFE2C55),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: const Color(0xFF0A0A0C), width: 1.2),
                            ),
                            child: Text(
                              unread > 99 ? '99+' : '$unread',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 9,
                                height: 1.3,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _publish(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        label: '发布作品',
        child: InkResponse(
          onTap: () {
            HapticFeedback.mediumImpact();
            onTap(2);
          },
          radius: 32,
          containedInkWell: false,
          highlightColor: Colors.transparent,
          splashColor: Colors.transparent,
          child: SizedBox(
            height: 56,
            child: Center(
              child: Container(
                width: 46,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Center(
                  child:
                      AppIcon(AppIcons.dy_plus, size: 20, color: Colors.black),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem(this.slot, this.label, this.icon);
  final int slot;
  final String label;
  final String icon;
}
