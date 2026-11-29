import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/video.dart';
import '../../../widgets/avatar.dart';
import '../../../widgets/douyin_icon.dart';

class ActionRail extends StatelessWidget {
  const ActionRail({
    super.key,
    required this.video,
    required this.onLike,
    required this.onComment,
    required this.onCollect,
    required this.onShare,
    required this.onFollow,
    required this.onOpenProfile,
    required this.onMusic,
  });

  final VideoItem video;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onCollect;
  final VoidCallback onShare;
  final VoidCallback onFollow;
  final VoidCallback onOpenProfile;
  final VoidCallback onMusic;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _Avatar(
            avatar: video.author.avatar,
            following: video.author.isFollowing,
            onTap: onOpenProfile,
            onFollow: onFollow),
        const SizedBox(height: T.x5),
        _Btn(
          type: DyIconType.heart,
          filled: video.isLiked,
          color: video.isLiked ? AppColors.like : Colors.white,
          text: Fmt.count(video.diggCount),
          onTap: onLike,
        ),
        const SizedBox(height: T.x4),
        _Btn(
          type: DyIconType.comment,
          text: Fmt.count(video.commentCount),
          onTap: onComment,
        ),
        const SizedBox(height: T.x4),
        _Btn(
          type: DyIconType.star,
          filled: video.isCollected,
          color: video.isCollected ? AppColors.warning : Colors.white,
          text: Fmt.count(video.collectCount),
          onTap: onCollect,
        ),
        const SizedBox(height: T.x4),
        _Btn(
          type: DyIconType.share,
          text: Fmt.count(video.shareCount),
          onTap: onShare,
        ),
        const SizedBox(height: 20),
        _Disc(onTap: onMusic),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.avatar,
    required this.following,
    required this.onTap,
    required this.onFollow,
  });

  final String avatar;
  final bool following;
  final VoidCallback onTap;
  final VoidCallback onFollow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 50,
      height: 63,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          GestureDetector(
            onTap: onTap,
            child: Avatar(
                url: avatar,
                size: 48,
                borderWidth: 1.5,
                borderColor: Colors.white),
          ),
          if (!following)
            Positioned(
              bottom: 0,
              child: GestureDetector(
                onTap: onFollow,
                child: Container(
                  width: 21,
                  height: 21,
                  decoration: const BoxDecoration(
                    color: AppColors.douyinRed,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, size: 15, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Btn extends StatelessWidget {
  const _Btn({
    required this.type,
    required this.text,
    required this.onTap,
    this.color = Colors.white,
    this.filled = false,
  });

  final DyIconType type;
  final String text;
  final VoidCallback onTap;
  final Color color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        children: [
          DouyinIcon(type, size: T.iconRail, color: color, filled: filled),
          const SizedBox(height: 2),
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: T.fs12,
              fontWeight: FontWeight.w500,
              height: 1.2,
              shadows: T.scrim,
            ),
          ),
        ],
      ),
    );
  }
}

class _Disc extends StatefulWidget {
  const _Disc({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_Disc> createState() => _DiscState();
}

class _DiscState extends State<_Disc> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: RotationTransition(
        turns: _c,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF1B1B1B),
            border: Border.all(color: Colors.white24, width: 6),
          ),
          child: const Icon(Icons.music_note, size: 18, color: Colors.white),
        ),
      ),
    );
  }
}
