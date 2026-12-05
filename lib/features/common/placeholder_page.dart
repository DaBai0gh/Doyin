import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// 占位页：直播 / 商城 / 扫一扫这类需要独立原生能力或独立后端的大模块
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.title,
    this.icon = AppIcons.construction_outlined,
    this.notes = const [],
  });

  final String title;
  final String icon;
  final List<String> notes;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 36),
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary.withOpacity(0.12),
                ),
                child: AppIcon(icon, size: 38, color: AppColors.primary),
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: Text(
                '$title 正在接',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 24),
            ...notes.map(
              (n) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 6, right: 8),
                      child: AppIcon(AppIcons.circle,
                          size: 5, color: AppColors.textTertiary),
                    ),
                    Expanded(
                      child: Text(
                        n,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
