import 'app_icon.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// 封面图：加载中给骨架色，失败给渐变，避免黑屏闪烁
class CoverImage extends StatelessWidget {
  const CoverImage({super.key, required this.url, this.fit = BoxFit.cover});

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _fallback();
    final dpr = MediaQuery.of(context).devicePixelRatio;
    return LayoutBuilder(
      builder: (context, box) {
        // 按屏幕实际像素解码，避免把整张大图读进内存
        final w = box.maxWidth.isFinite ? (box.maxWidth * dpr).round() : null;
        return CachedNetworkImage(
          imageUrl: url,
          httpHeaders: const {'Referer': 'https://www.douyin.com/'},
          memCacheWidth: w != null && w > 0 ? w : null,
          maxWidthDiskCache: w != null && w > 0 ? w : null,
          fit: fit,
          fadeInDuration: const Duration(milliseconds: 180),
          placeholder: (_, __) => _skeleton(),
          errorWidget: (_, __, ___) => _fallback(),
        );
      },
    );
  }

  Widget _skeleton() => Container(color: AppColors.surfaceHigh);

  Widget _fallback() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1D1F2B), Color(0xFF2C2036)],
          ),
        ),
        alignment: Alignment.center,
        child: const AppIcon(
          AppIcons.movie_outlined,
          color: AppColors.textTertiary,
          size: 34,
        ),
      );
}
