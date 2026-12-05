import 'app_icon.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// 圆形头像，带占位与失败兜底（第三方网络环境经常 403）
class Avatar extends StatelessWidget {
  const Avatar({
    super.key,
    required this.url,
    this.size = 44,
    this.borderColor,
    this.borderWidth = 0,
  });

  final String url;
  final double size;
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final inner = ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: url.isEmpty
            ? _fallback()
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                alignment: Alignment.center,
                fadeInDuration: const Duration(milliseconds: 150),
                placeholder: (_, __) => _fallback(),
                errorWidget: (_, __, ___) => _fallback(),
              ),
      ),
    );
    if (borderWidth <= 0) return inner;
    return Container(
      padding: EdgeInsets.all(borderWidth),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border:
            Border.all(color: borderColor ?? Colors.white, width: borderWidth),
      ),
      child: inner,
    );
  }

  Widget _fallback() => Container(
        color: AppColors.surfaceHigh,
        alignment: Alignment.center,
        child: AppIcon(AppIcons.person,
            size: size * 0.55, color: AppColors.textTertiary),
      );
}
