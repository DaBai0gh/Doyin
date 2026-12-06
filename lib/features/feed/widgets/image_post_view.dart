import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import '../../../data/models/video.dart';
import '../../../widgets/cover_image.dart';
import '../../../widgets/app_icon.dart';

/// 图文作品（抖音的「图文」）：左右滑动看图，右上角显示 1/3。
/// 单图时铺满，多图时可以横滑；点一下右半边翻页，跟抖音一致。
class ImagePostView extends StatefulWidget {
  const ImagePostView({super.key, required this.video, this.active = true});

  final VideoItem video;
  final bool active;

  @override
  State<ImagePostView> createState() => _ImagePostViewState();
}

class _ImagePostViewState extends State<ImagePostView> {
  late final PageController _pc = PageController();
  int _index = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _next() {
    if (widget.video.images.length < 2) return;
    final next = (_index + 1) % widget.video.images.length;
    _pc.animateToPage(
      next,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.video.images;
    if (images.isEmpty) {
      return CoverImage(url: widget.video.cover);
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _next,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            controller: _pc,
            itemCount: images.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (context, i) => Container(
              color: Colors.black,
              child: CoverImage(url: images[i], fit: BoxFit.contain),
            ),
          ),
          if (images.length > 1)
            Positioned(
              top: 12,
              right: 12,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(.45),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '${_index + 1}/${images.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    shadows: T.scrim,
                  ),
                ),
              ),
            ),
          // 底部小圆点
          if (images.length > 1)
            Positioned(
              left: 0,
              right: 0,
              bottom: 18,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < images.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _index ? 16 : 5,
                      height: 5,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? Colors.white
                            : Colors.white.withOpacity(.45),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
          // 图文提示
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(.45),
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(AppIcons.photo_library_outlined,
                      size: 12, color: Colors.white),
                  SizedBox(width: 4),
                  Text('图文',
                      style: TextStyle(color: Colors.white, fontSize: 11)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
