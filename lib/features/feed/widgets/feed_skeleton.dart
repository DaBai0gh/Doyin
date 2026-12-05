import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../widgets/traces_loader.dart';

/// 首屏骨架：比转圈更快给到"有内容"的感知
class FeedSkeleton extends StatefulWidget {
  const FeedSkeleton({super.key});

  @override
  State<FeedSkeleton> createState() => _FeedSkeletonState();
}

class _FeedSkeletonState extends State<FeedSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final o = 0.35 + _c.value * 0.25;
        Widget bar(double w, double h, {double r = 6}) => Container(
              width: w,
              height: h,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(o * 0.35),
                borderRadius: BorderRadius.circular(r),
              ),
            );
        return Container(
          color: Colors.black,
          child: Stack(
            children: [
              // 音迹流动：代替干等的转圈
              const Center(child: TracesLoader(size: 140, strokeWidth: 5)),
              // 右侧互动位
              Positioned(
                right: 12,
                bottom: 150,
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(o * 0.3),
                      ),
                    ),
                    const SizedBox(height: 24),
                    for (var i = 0; i < 3; i++) ...[
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(o * 0.3),
                        ),
                      ),
                      const SizedBox(height: 6),
                      bar(24, 9),
                      const SizedBox(height: 14),
                    ],
                  ],
                ),
              ),
              // 左下文案
              Positioned(
                left: T.gutter,
                right: T.railWidth + 12,
                bottom: 96,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    bar(96, 15),
                    const SizedBox(height: 12),
                    bar(double.infinity, 13),
                    const SizedBox(height: 7),
                    bar(200, 13),
                    const SizedBox(height: 14),
                    bar(140, 11),
                  ],
                ),
              ),
              // 顶部 tab
              Positioned(
                top: MediaQuery.of(context).padding.top + 12,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    bar(34, 16),
                    const SizedBox(width: 26),
                    bar(34, 16),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
