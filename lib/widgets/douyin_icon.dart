import 'package:flutter/material.dart';

import 'app_icon.dart';

enum DyIconType { heart, comment, star, share, play }

/// 互动区用字节 IconPark 的字形，和抖音自家图标同源；
/// 其他界面图标仍是 Lucide，两者描边都是 2px，粗细一致不会打架。
class DouyinIcon extends StatelessWidget {
  const DouyinIcon(
    this.type, {
    super.key,
    this.size = 34,
    this.color = Colors.white,
    this.filled = false,
    this.glow = true,
  });

  final DyIconType type;
  final double size;
  final Color color;
  final bool filled;
  final bool glow;

  String get _icon => switch (type) {
        DyIconType.heart => AppIcons.dy_like,
        DyIconType.comment => AppIcons.dy_comment,
        DyIconType.star => AppIcons.dy_star,
        DyIconType.share => AppIcons.dy_share,
        DyIconType.play => AppIcons.play_arrow,
      };

  @override
  Widget build(BuildContext context) => AppIcon(
        _icon,
        size: size,
        color: color,
        filled: filled,
        shadows: glow
            ? const [Shadow(color: Color(0x99000000), blurRadius: 6)]
            : null,
      );
}
