import 'package:flutter/material.dart';

/// 互动图标。之前用内联 SVG，心形和评论气泡在部分机型上渲染不出来，
/// 这里换回 Material 字形（形状和抖音非常接近），保证一定能显示。
enum DyIconType { heart, comment, star, share, play }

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

  IconData get _icon => switch (type) {
        DyIconType.heart =>
          filled ? Icons.favorite_rounded : Icons.favorite_border_rounded,
        DyIconType.comment => filled
            ? Icons.chat_bubble_rounded
            : Icons.chat_bubble_outline_rounded,
        DyIconType.star =>
          filled ? Icons.star_rounded : Icons.star_border_rounded,
        DyIconType.share => Icons.reply_rounded,
        DyIconType.play => Icons.play_arrow_rounded,
      };

  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      _icon,
      size: size,
      color: color,
      shadows:
          glow ? const [Shadow(color: Color(0x99000000), blurRadius: 8)] : null,
    );
    // 分享是箭头，抖音朝右，这里水平翻转
    return type == DyIconType.share
        ? Transform.flip(flipX: true, child: icon)
        : icon;
  }
}
