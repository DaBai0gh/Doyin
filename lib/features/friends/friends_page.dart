import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../feed/feed_page.dart';

/// 关注流保持原来的视频与手势，页头明确它属于朋友页。
class FriendsPage extends StatelessWidget {
  const FriendsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const FeedPage(showTabs: false, initialTab: 0),
        // 跟首页顶栏同一条 48 高的轴，副标题放在标题下方 2px
        Positioned(
          top: MediaQuery.of(context).padding.top,
          left: 72,
          right: 72,
          child: IgnorePointer(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: const Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '朋友',
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    '关注的人 · 最新动态',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.2,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
