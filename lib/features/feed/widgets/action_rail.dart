import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/video.dart';
import '../../../widgets/avatar.dart';

/// 右侧互动栏（墨影版）：玻璃圆钮 + 细描边，选中态用主色发光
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
        _AvatarWithFollow(
          avatar: video.author.avatar,
          following: video.author.isFollowing,
          onTap: onOpenProfile,
          onFollow: onFollow,
        ),
        const SizedBox(height: 18),
        _GlassButton(
          icon: video.isLiked
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
          color: video.isLiked ? AppColors.like : Colors.white,
          glow: video.isLiked ? AppColors.like : null,
          label: Fmt.count(video.diggCount),
          onTap: onLike,
        ),
        const SizedBox(height: 14),
        _GlassButton(
          icon: Icons.chat_bubble_outline_rounded,
          label: Fmt.count(video.commentCount),
          onTap: onComment,
        ),
        const SizedBox(height: 14),
        _GlassButton(
          icon: video.isCollected
              ? Icons.bookmark_rounded
              : Icons.bookmark_border_rounded,
          color: video.isCollected ? AppColors.accent : Colors.white,
          glow: video.isCollected ? AppColors.accent : null,
          label: Fmt.count(video.collectCount),
          onTap: onCollect,
        ),
        const SizedBox(height: 14),
        _GlassButton(
          icon: Icons.ios_share_rounded,
          label: Fmt.count(video.shareCount),
          onTap: onShare,
        ),
        const SizedBox(height: 16),
        _MusicDisc(onTap: onMusic),
      ],
    );
  }
}

class _AvatarWithFollow extends StatelessWidget {
  const _AvatarWithFollow({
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
      width: 54,
      height: 62,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          GestureDetector(
            onTap: onTap,
            child: Avatar(
              url: avatar,
              size: 50,
              borderWidth: 2,
              borderColor: AppColors.primary.withOpacity(0.75),
            ),
          ),
          if (!following)
            Positioned(
              bottom: 0,
              child: GestureDetector(
                onTap: onFollow,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(colors: AppColors.brandGradient),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add_rounded,
                      size: 16, color: Color(0xFF08251A)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color = Colors.white,
    this.glow,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withOpacity(0.10),
              border:
                  Border.all(color: Colors.white.withOpacity(0.14), width: 0.8),
              boxShadow: glow == null
                  ? null
                  : [
                      BoxShadow(
                        color: glow!.withOpacity(0.35),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ],
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black54, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }
}

class _MusicDisc extends StatefulWidget {
  const _MusicDisc({required this.onTap});
  final VoidCallback onTap;

  @override
  State<_MusicDisc> createState() => _MusicDiscState();
}

class _MusicDiscState extends State<_MusicDisc>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 5),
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
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.10),
            border:
                Border.all(color: Colors.white.withOpacity(0.14), width: 0.8),
          ),
          child: const Icon(Icons.graphic_eq_rounded,
              size: 20, color: Colors.white),
        ),
      ),
    );
  }
}
