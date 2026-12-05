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
        Positioned(
          top: MediaQuery.of(context).padding.top,
          left: 60,
          right: 60,
          child: const IgnorePointer(
            child: SizedBox(
              height: 48,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('朋友',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  Text('关注的人 · 最新动态',
                      style: TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
