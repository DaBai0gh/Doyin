import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import 'app_icon.dart';

/// 圆形头像。
/// 用 DecorationImage + BoxFit.cover 铺满，边框画在上层而不是用 padding 撑开，
/// 否则边框和图片之间会露出一圈底色（之前那个「没盖住圆圈」的 bug 就是它）。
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
    final hasBorder = borderWidth > 0;
    return Semantics(
      image: true,
      label: url.isEmpty ? '默认头像' : '用户头像',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ClipOval(
              child: DecoratedBox(
                decoration: const BoxDecoration(color: AppColors.surfaceHigh),
                child: url.isEmpty
                    ? _fallback()
                    : CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        fadeInDuration: const Duration(milliseconds: 150),
                        memCacheWidth: (size * 3).round(),
                        placeholder: (_, __) => _fallback(),
                        errorWidget: (_, __, ___) => _fallback(),
                      ),
              ),
            ),
            // 边框压在图片上，图片始终铺满整个圆
            if (hasBorder)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: borderColor ?? Colors.white,
                      width: borderWidth,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _fallback() => Center(
        child: AppIcon(
          AppIcons.person,
          // 之前 0.55 太大，顶到圆边；0.42 才像占位头像
          size: size * 0.42,
          color: AppColors.textTertiary,
        ),
      );
}
