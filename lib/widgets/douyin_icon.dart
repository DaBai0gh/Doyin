import 'package:flutter/material.dart';

import 'app_icon.dart';

enum DyIconType { heart, comment, star, share, play }

/// Feed controls use the same upstream Lucide artwork as the rest of Traces.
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
        DyIconType.heart => AppIcons.favorite,
        DyIconType.comment => AppIcons.mode_comment,
        DyIconType.star => AppIcons.star_rounded,
        DyIconType.share => AppIcons.share,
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
