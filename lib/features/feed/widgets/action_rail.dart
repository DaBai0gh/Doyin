import '../../../widgets/app_icon.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/video.dart';
import '../../../widgets/avatar.dart';
import '../../../widgets/peek_preview.dart';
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
            video: video,
            avatar: video.author.avatar,
            following: video.author.isFollowing,
            onTap: onOpenProfile,
            onFollow: onFollow),
        const SizedBox(height: 14),
        _Btn(
          type: DyIconType.heart,
          filled: video.isLiked,
          color: video.isLiked ? AppColors.like : Colors.white,
          text: Fmt.count(video.diggCount),
          onTap: onLike,
        ),
        const SizedBox(height: 12),
        _Btn(
          type: DyIconType.comment,
          text: Fmt.count(video.commentCount),
          onTap: onComment,
        ),
        const SizedBox(height: 12),
        _Btn(
          type: DyIconType.star,
          filled: video.isCollected,
          color: video.isCollected ? AppColors.warning : Colors.white,
          text: Fmt.count(video.collectCount),
          onTap: onCollect,
        ),
        const SizedBox(height: 12),
        _Btn(
          type: DyIconType.share,
          text: Fmt.count(video.shareCount),
          onTap: onShare,
        ),
        const SizedBox(height: 16),
        _Disc(onTap: onMusic, avatar: video.author.avatar),
      ],
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({
    required this.video,
    required this.avatar,
    required this.following,
    required this.onTap,
    required this.onFollow,
  });

  final VideoItem video;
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
          PeekPreview(
            longPressDelay: const Duration(milliseconds: 280),
            preview: (_) => _AuthorPeek(video: video),
            actions: [
              PeekAction(
                icon: AppIcons.person,
                label: '进入主页',
                onSelected: onTap,
              ),
              if (!following)
                PeekAction(
                  icon: AppIcons.person_add_alt_1,
                  label: '关注 ${video.author.nickname}',
                  onSelected: onFollow,
                ),
            ],
            child: GestureDetector(
              onTap: onTap,
              child: Avatar(
                  url: avatar,
                  size: 48,
                  borderWidth: 1.5,
                  borderColor: Colors.white),
            ),
          ),
          if (!following)
            Positioned(
              bottom: 0,
              child: GestureDetector(
                onTap: onFollow,
                child: Container(
                  width: 19,
                  height: 19,
                  decoration: const BoxDecoration(
                    color: AppColors.douyinRed,
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon(AppIcons.add,
                      size: 13, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 按压缩放 + 点赞弹跳
class _Btn extends StatefulWidget {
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
  State<_Btn> createState() => _BtnState();
}

class _BtnState extends State<_Btn> with TickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 70),
    lowerBound: 0.88,
    upperBound: 1.0,
    value: 1.0,
  );
  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
    lowerBound: 1.0,
    upperBound: 1.22,
    value: 1.0,
  );

  @override
  void dispose() {
    _press.dispose();
    _pop.dispose();
    super.dispose();
  }

  void _down(_) {
    if (!MediaQuery.of(context).disableAnimations) _press.reverse();
  }

  void _up(_) => _press.forward();

  void _tap() {
    widget.onTap();
    if (!MediaQuery.of(context).disableAnimations) {
      _pop.forward(from: 1.0).then((_) {
        if (mounted) _pop.reverse();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: switch (widget.type) {
        DyIconType.heart => widget.filled ? '取消点赞' : '点赞',
        DyIconType.comment => '评论',
        DyIconType.star => widget.filled ? '取消收藏' : '收藏',
        DyIconType.share => '分享',
        DyIconType.play => '播放',
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        // HIG：控件默认 44x44，这里用 48 宽保证拇指好点
        onTapDown: _down,
        onTapUp: _up,
        onTapCancel: () => _press.forward(),
        onTap: _tap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Column(
            children: [
              ScaleTransition(
                scale: _press,
                child: ScaleTransition(
                  scale: _pop,
                  child: DouyinIcon(
                    widget.type,
                    size: 36,
                    color: widget.color,
                    filled: widget.filled,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                transitionBuilder: (child, anim) => SlideTransition(
                  position: Tween(begin: const Offset(0, 0.6), end: Offset.zero)
                      .animate(anim),
                  child: FadeTransition(opacity: anim, child: child),
                ),
                child: Text(
                  widget.text,
                  key: ValueKey(widget.text),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: T.fs12,
                    fontWeight: FontWeight.w500,
                    height: 1.2,
                    shadows: T.scrim,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Disc extends StatefulWidget {
  const _Disc({required this.onTap, required this.avatar});
  final VoidCallback onTap;
  final String avatar;

  @override
  State<_Disc> createState() => _DiscState();
}

class _DiscState extends State<_Disc> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  )..repeat();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '原声',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Center(
              child: RotationTransition(
            turns: _c,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF1B1B1B),
                border: Border.all(color: Colors.white24, width: 4),
              ),
              child: ClipOval(child: Avatar(url: widget.avatar, size: 32)),
            ),
          )),
        ),
      ),
    );
  }
}

/// 作者长按预览：头像 + 昵称 + 数据
class _AuthorPeek extends StatelessWidget {
  const _AuthorPeek({required this.video});
  final VideoItem video;

  @override
  Widget build(BuildContext context) {
    final u = video.author;
    return ColoredBox(
      color: const Color(0xFF17171A),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Avatar(url: u.avatar, size: 104),
            const SizedBox(height: 14),
            Text(u.nickname,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
            if (u.signature.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(u.signature,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textSecondary)),
            ],
            const SizedBox(height: 10),
            Text(
              '${Fmt.count(u.followerCount)} 粉丝 · 获赞 ${Fmt.count(u.likeCount)}',
              style:
                  const TextStyle(fontSize: 13, color: AppColors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
