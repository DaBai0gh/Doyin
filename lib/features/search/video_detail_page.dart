import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/video.dart';
import '../../state/video_pool.dart';
import '../comments/comment_sheet.dart';
import '../feed/video_card.dart';
import '../feed/video_actions.dart';
import '../feed/ai_summary_sheet.dart';
import '../music/music_page.dart';
import '../../state/auth_state.dart';
import '../auth/douyin_login_page.dart';
import '../profile/user_profile_page.dart';

/// 从搜索结果/主页封面点进来的沉浸式播放页（竖向继续滑）
class VideoDetailPage extends StatefulWidget {
  const VideoDetailPage({
    super.key,
    required this.videos,
    this.initialIndex = 0,
  });

  final List<VideoItem> videos;
  final int initialIndex;

  @override
  State<VideoDetailPage> createState() => _VideoDetailPageState();
}

class _VideoDetailPageState extends State<VideoDetailPage> {
  late final VideoPool _pool = VideoPool();
  late final PageController _pc = PageController(
    initialPage: widget.initialIndex,
  );
  late List<VideoItem> _list = List.of(widget.videos);
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    _pc.dispose();
    _pool.disposeAll();
    super.dispose();
  }

  void _update(VideoItem v) {
    final i = _list.indexWhere((e) => e.id == v.id);
    if (i < 0) return;
    setState(() => _list[i] = v);
  }

  Future<void> _like(VideoItem v) async {
    final api = context.read<DouyinApi>();
    final target = !v.isLiked;
    _update(
      v.copyWith(isLiked: target, diggCount: v.diggCount + (target ? 1 : -1)),
    );
    try {
      await api.likeVideo(v.id, target);
    } catch (_) {
      _update(v);
    }
  }

  Future<void> _collect(VideoItem v) async {
    final api = context.read<DouyinApi>();
    final target = !v.isCollected;
    _update(
      v.copyWith(
        isCollected: target,
        collectCount: v.collectCount + (target ? 1 : -1),
      ),
    );
    try {
      await api.collectVideo(v.id, target);
    } catch (_) {
      _update(v);
    }
  }

  void _requireLogin(VoidCallback action) {
    if (context.read<AuthState>().loggedIn) {
      action();
      return;
    }
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => const DouyinLoginPage()));
  }

  @override
  Widget build(BuildContext context) {
    return Provider<VideoPool>.value(
      value: _pool,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            PageView.builder(
              controller: _pc,
              scrollDirection: Axis.vertical,
              itemCount: _list.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) {
                final v = _list[i];
                return VideoCard(
                  key: ValueKey(v.id),
                  video: v,
                  active: i == _index,
                  onLike: () => _requireLogin(() => _like(v)),
                  onComment: () => showCommentSheet(context, video: v),
                  onCollect: () => _requireLogin(() => _collect(v)),
                  onShare: () => showVideoShare(context, v),
                  onFollow: () =>
                      context.read<DouyinApi>().followUser(v.author.uid, true),
                  onOpenProfile: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => UserProfilePage(uid: v.author.uid),
                    ),
                  ),
                  onMore: () => showVideoMenu(context, v),
                  onMusic: () async {
                    await Navigator.push(context,
                        MaterialPageRoute(builder: (_) => MusicPage(video: v)));
                  },
                  onLongPressMenu: () => showVideoMenu(context, v),
                );
              },
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top + 4,
              left: 4,
              child: IconButton(
                icon: const AppIcon(
                  AppIcons.arrow_back_ios_new,
                  color: Colors.white,
                  size: 20,
                ),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            // 详情页的 AI 总结入口：图文作品同样能总结，不依赖 playUrl
            Positioned(
              top: MediaQuery.of(context).padding.top + 4,
              right: 8,
              child: TextButton.icon(
                style: TextButton.styleFrom(
                  backgroundColor: Colors.black.withOpacity(.35),
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  minimumSize: const Size(0, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                onPressed: () {
                  final v = _list[_index];
                  showAiSummary(
                    context,
                    v,
                    sourceLabel:
                        v.isImagePost ? '依据图文文案与前 10 条评论提炼' : '依据文案与前 10 条评论提炼',
                  );
                },
                icon: const AppIcon(AppIcons.info_outline, size: 16),
                label: const Text(
                  'AI 总结',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 主页/搜索里的小封面通用组件
class VideoCoverTile extends StatelessWidget {
  const VideoCoverTile({
    super.key,
    required this.video,
    required this.onTap,
    this.showPlayCount = true,
  });

  final VideoItem video;
  final VoidCallback onTap;
  final bool showPlayCount;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: AppColors.surfaceHigh),
          if (showPlayCount)
            const Positioned(
              left: 5,
              bottom: 5,
              child: Row(
                children: [
                  AppIcon(AppIcons.play_arrow, size: 12, color: Colors.white),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
