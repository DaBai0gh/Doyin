import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 抖音互动图标：点赞/评论取自 douyin-vue 的同款路径（1024 视口），
/// 收藏用抖音网页版真实星形（24 视口），分享用抖音的弯箭头。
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

  // ---- 抖音原版路径 ----
  static const _heart =
      'M739.584 70.592c-92.224 0-177.792 63.04-228.224 109.568'
      'C460.864 133.632 375.36 70.592 283.008 70.592 108.48 70.592 0 176.96 0 348.16'
      '0 492.8 130.688 608.256 131.2 608.64l340.544 328.512'
      'c10.432 10.432 24.448 16.256 39.552 16.256s29.056-5.824 39.296-16'
      'l341.248-328.64c30.656-29.376 130.752-134.848 130.752-260.544'
      'C1022.656 176.96 914.176 70.592 739.584 70.592z';

  static const _comment =
      'M981.8 601.5c28-48.5 42.2-100.1 42.2-153.5s-14.2-105-42.2-153.5'
      'c-26.5-45.8-64.1-86.7-111.9-121.6C773.8 102.7 646.7 64 512 64'
      's-261.8 38.7-357.8 108.9c-47.8 34.9-85.4 75.9-111.9 121.6'
      'C14.2 343 0 394.6 0 448s14.2 105 42.2 153.5c26.5 45.8 64.1 86.7 111.9 121.6'
      'C250.2 793.3 377.3 832 512 832c47.3 0 93.6-4.8 138-14l263.1 74.4'
      'c3.2 0.9 6.5 1.4 9.8 1.4 10.9 0 21.4-5 28.4-13.8'
      '9-11.5 10.2-27.3 2.9-40l-71.9-126.2c41.9-32.8 75.3-70.6 99.5-112.3z'
      'M252 520c-39.8 0-72-32.2-72-72s32.2-72 72-72 72 32.2 72 72-32.2 72-72 72z'
      'm260 0c-39.8 0-72-32.2-72-72s32.2-72 72-72 72 32.2 72 72-32.2 72-72 72z'
      'm260 0c-39.8 0-72-32.2-72-72s32.2-72 72-72 72 32.2 72 72-32.2 72-72 72z';

  static const _star = 'M11.569 4.675a.98.98 0 0 1 1.862 0l1.458 4.071 4.159.19'
      'c.918.042 1.295 1.252.575 1.85l-3.257 2.706 1.112 4.189'
      'c.245.925-.74 1.673-1.507 1.143l-3.471-2.4-3.471 2.4'
      'c-.767.53-1.753-.218-1.507-1.143l1.112-4.19-3.257-2.705'
      'c-.72-.598-.343-1.808.575-1.85l4.159-.19 1.458-4.071z';

  static const _share =
      'M13.2 5.2a1 1 0 0 1 1.66-.75l8 6.5a1 1 0 0 1 0 1.5l-8 6.5'
      'a1 1 0 0 1-1.66-.75v-3.6C8.6 14.6 5.2 16.4 2.6 19.4'
      'c-.6.7-1.7.2-1.6-.7C1.6 11.6 6.3 7.4 13.2 6.6V5.2z';

  static const _play = 'M8 5v14l11-7z';

  (String, double, bool) get _spec => switch (type) {
        DyIconType.heart => (_heart, 1024, filled),
        DyIconType.comment => (_comment, 1024, filled),
        DyIconType.star => (_star, 24, filled),
        DyIconType.share => (_share, 24, filled),
        DyIconType.play => (_play, 24, true),
      };

  @override
  Widget build(BuildContext context) {
    final (d, vb, fill) = _spec;
    final svg = '<svg viewBox="0 0 $vb $vb" xmlns="http://www.w3.org/2000/svg">'
        '<path d="$d" fill="${fill ? '#FFFFFF' : 'none'}" '
        'stroke="${fill ? 'none' : '#FFFFFF'}" '
        'stroke-width="${vb == 1024 ? 105 : 2.3}" '
        'stroke-linejoin="round" stroke-linecap="round"/></svg>';

    Widget icon = SvgPicture.string(
      svg,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    );

    if (glow) {
      // 底下垫一层放大的深色，模拟抖音那种压在画面上的立体感
      icon = Stack(
        alignment: Alignment.center,
        children: [
          SvgPicture.string(
            svg,
            width: size * 1.12,
            height: size * 1.12,
            colorFilter: ColorFilter.mode(
              Colors.black.withOpacity(0.28),
              BlendMode.srcIn,
            ),
          ),
          icon,
        ],
      );
    }
    return SizedBox(width: size, height: size, child: icon);
  }
}
