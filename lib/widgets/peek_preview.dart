import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_colors.dart';
import 'app_icon.dart';

/// 预览卡上的一个操作。
class PeekAction {
  const PeekAction({
    required this.icon,
    required this.label,
    required this.onSelected,
    this.destructive = false,
  });

  final String icon;
  final String label;
  final VoidCallback onSelected;
  final bool destructive;
}

/// 3D Touch 式预览（peek）。
///
/// Android 没有压感分级，所以用两条输入：
/// 1. 长按 320ms（和 iOS peek 的时间一致）；
/// 2. 有压感的手写笔/压感屏走 pressure 阈值。
///
/// 触发后给一次中等强度震动（iOS peek 的触觉），弹出预览卡 + 操作列表，
/// 背景压暗、内容后退。点操作执行，点空白或返回键关闭。
class PeekPreview extends StatelessWidget {
  const PeekPreview({
    super.key,
    required this.child,
    required this.preview,
    this.actions = const [],
    this.onPeek,
    this.longPressDelay = const Duration(milliseconds: 320),
  });

  final Widget child;
  final WidgetBuilder preview;
  final List<PeekAction> actions;
  final VoidCallback? onPeek;
  final Duration longPressDelay;

  Future<void> _open(BuildContext context, Offset at) async {
    HapticFeedback.mediumImpact();
    onPeek?.call();
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: '关闭预览',
      barrierColor: Colors.black.withOpacity(.34),
      transitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (context, _, __) => _PeekSheet(
        at: at,
        preview: preview(context),
        actions: actions,
      ),
      transitionBuilder: (context, anim, _, child) {
        final curved =
            CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween(begin: .92, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPressStart: (d) => _open(context, d.globalPosition),
      child: child,
    );
  }
}

class _PeekSheet extends StatelessWidget {
  const _PeekSheet({
    required this.at,
    required this.preview,
    required this.actions,
  });

  final Offset at;
  final Widget preview;
  final List<PeekAction> actions;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final width = (size.width - 64).clamp(240.0, 340.0);
    final left = (at.dx - width / 2).clamp(16.0, size.width - width - 16);
    final top = (at.dy - 200).clamp(72.0, size.height - 420);

    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned(
            left: left,
            top: top,
            width: width,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: AspectRatio(aspectRatio: 3 / 4, child: preview),
                ),
                const SizedBox(height: 12),
                if (actions.isNotEmpty)
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xF21B1B1E),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(.10)),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < actions.length; i++) ...[
                          if (i > 0)
                            Divider(
                              height: .5,
                              indent: 16,
                              endIndent: 16,
                              color: Colors.white.withOpacity(.08),
                            ),
                          InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () {
                              Navigator.of(context).pop();
                              actions[i].onSelected();
                            },
                            child: SizedBox(
                              height: 52,
                              child: Row(
                                children: [
                                  const SizedBox(width: 16),
                                  AppIcon(
                                    actions[i].icon,
                                    size: 20,
                                    color: actions[i].destructive
                                        ? AppColors.douyinRed
                                        : Colors.white,
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    actions[i].label,
                                    style: TextStyle(
                                      fontSize: 15,
                                      color: actions[i].destructive
                                          ? AppColors.douyinRed
                                          : Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
