import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../data/api/douyin_api.dart';
import '../../data/local/local_store.dart';
import '../../state/auth_state.dart';
import '../../data/models/video.dart';
import '../../state/feed_controller.dart';
import '../../state/video_pool.dart';
import '../comments/comment_sheet.dart';
import '../drawer/side_drawer.dart';
import '../profile/user_profile_page.dart';
import '../search/search_page.dart';
import '../auth/douyin_login_page.dart';
import 'video_card.dart';
import 'widgets/feed_skeleton.dart';

/// 首页：关注 / 推荐 双流，竖向整屏滑动。
class FeedPage extends StatefulWidget {
  const FeedPage({super.key, this.showTabs = true, this.initialTab = 1});

  final bool showTabs;

  /// 0 = 关注流，1 = 推荐流
  final int initialTab;

  @override
  State<FeedPage> createState() => FeedPageState();
}

class FeedPageState extends State<FeedPage> {
  late final DouyinApi _api = context.read<DouyinApi>();
  late final VideoPool _pool = VideoPool();
  late final FeedController _following = FeedController(
    api: _api,
    type: FeedType.following,
  );
  late final FeedController _recommend = FeedController(
    api: _api,
    type: FeedType.recommend,
  );
  late int _tab = widget.initialTab; // 0 关注 1 推荐

  @override
  void initState() {
    super.initState();
    _recommend.onWatch = LocalStore.instance.addHistory;
    _following.onWatch = LocalStore.instance.addHistory;
    _recommend.refresh();
    _following.refresh();
  }

  @override
  void dispose() {
    _following.dispose();
    _recommend.dispose();
    _pool.disposeAll();
    super.dispose();
  }

  FeedController get _current => _tab == 0 ? _following : _recommend;

  /// 供双击底栏调用
  void refreshCurrent() => _current.refresh();

  @override
  Widget build(BuildContext context) {
    return Provider<VideoPool>.value(
      value: _pool,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            // 快手那样：左右滑也能切「关注 / 推荐」
            GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragEnd: (d) {
                final v = d.primaryVelocity ?? 0;
                if (v < -350 && _tab == 0) {
                  setState(() => _tab = 1);
                  _recommend.loadMore();
                } else if (v > 350 && _tab == 1) {
                  setState(() => _tab = 0);
                  _following.loadMore();
                }
              },
              child: IndexedStack(
                index: _tab,
                children: [
                  _FeedList(controller: _following),
                  _FeedList(controller: _recommend),
                ],
              ),
            ),
            Positioned(
              top: MediaQuery.of(context).padding.top,
              left: 0,
              right: 0,
              child: _TopBar(
                tab: _tab,
                showTabs: widget.showTabs,
                onTab: (i) {
                  setState(() => _tab = i);
                  _current.loadMore();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.tab,
    required this.showTabs,
    required this.onTab,
  });

  final int tab;
  final bool showTabs;
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              icon: const Icon(Icons.menu, color: Colors.white, size: 26),
              onPressed: () => showSideDrawer(context),
            ),
          ),
          if (showTabs)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _TabItem(text: '关注', selected: tab == 0, onTap: () => onTab(0)),
                const SizedBox(width: 26),
                _TabItem(text: '推荐', selected: tab == 1, onTap: () => onTab(1)),
              ],
            ),
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              icon: const Icon(Icons.search, color: Colors.white, size: 26),
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const SearchPage())),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            text,
            style: TextStyle(
              color: selected ? Colors.white : Colors.white60,
              fontSize: selected ? 17 : 16,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          const SizedBox(height: 4),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: selected ? 20 : 0,
            height: 2.5,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedList extends StatefulWidget {
  const _FeedList({required this.controller});

  final FeedController controller;

  @override
  State<_FeedList> createState() => _FeedListState();
}

class _FeedListState extends State<_FeedList> {
  PageController? _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    widget.controller.addListener(_onChanged);
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final videos = c.videos;

    if (c.loading && videos.isEmpty) {
      return const FeedSkeleton();
    }
    if (videos.isEmpty) {
      return _FeedEmpty(text: c.error ?? '这里还没有内容，去推荐看看吧', onRetry: c.refresh);
    }

    return GestureDetector(
      // 刷新手势：下拉不明显，这里用长按顶区以外的方式，改为底部提示 + 编程刷新
      onLongPress: null,
      child: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        itemCount: videos.length,
        onPageChanged: c.onPageChanged,
        itemBuilder: (context, i) {
          final v = videos[i];
          final active = i == c.currentIndex;
          return VideoCard(
            key: ValueKey(v.id),
            video: v,
            active: active,
            onLike: () => _requireLogin(context, () => c.toggleLike(v)),
            onComment: () => _openComments(context, v, c),
            onCollect: () => _requireLogin(context, () => c.toggleCollect(v)),
            onShare: () => _share(context, v),
            onMusic: () => _showMusic(context, v),
            onLongPressMenu: () => _more(context, v, c),
            onFollow: () =>
                _requireLogin(context, () => _follow(context, v, c)),
            onOpenProfile: () => _openProfile(context, v),
            onMore: () => _more(context, v, c),
          );
        },
      ),
    );
  }

  /// 需要登录才能做的操作：未登录就提示并给入口
  void _requireLogin(BuildContext context, VoidCallback action) {
    final auth = context.read<AuthState>();
    if (auth.loggedIn) {
      action();
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('登录后才能操作'),
          duration: const Duration(seconds: 3),
          action: SnackBarAction(
            label: '去登录',
            textColor: AppColors.douyinCyan,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DouyinLoginPage()),
            ),
          ),
        ),
      );
  }

  void _openComments(BuildContext context, VideoItem v, FeedController c) {
    showCommentSheet(context, video: v, onSent: () => c.bumpCommentCount(v.id));
  }

  void _follow(BuildContext context, VideoItem v, FeedController c) {
    c.toggleFollow(v);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          v.author.isFollowing ? '已取消关注' : '已关注 ${v.author.nickname}',
        ),
        duration: const Duration(milliseconds: 1200),
      ),
    );
  }

  void _openProfile(BuildContext context, VideoItem v) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => UserProfilePage(uid: v.author.uid)),
    );
  }

  void _showMusic(BuildContext context, VideoItem v) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.graphic_eq,
                  size: 30, color: AppColors.textSecondary),
              const SizedBox(height: 10),
              Text(
                v.musicTitle ?? '原声 - ${v.author.nickname}',
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Text('${v.author.nickname} 的作品',
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.textTertiary)),
            ],
          ),
        ),
      ),
    );
  }

  void _share(BuildContext context, VideoItem v) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                const _ShareTarget(
                    icon: Icons.chat_bubble_outline, label: '私信'),
                _ShareTarget(
                  icon: Icons.link,
                  label: '复制链接',
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(
                          text: 'https://www.douyin.com/video/${v.id}'),
                    );
                    Navigator.of(sheetCtx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('链接已复制')),
                    );
                  },
                ),
                const _ShareTarget(
                    icon: Icons.download_outlined, label: '保存本地'),
                const _ShareTarget(icon: Icons.flag_outlined, label: '举报'),
              ],
            ),
            const SizedBox(height: 8),
            const Divider(),
            ListTile(
              dense: true,
              leading: const Icon(Icons.thumb_down_alt_outlined, size: 20),
              title: const Text('不感兴趣', style: TextStyle(fontSize: 14)),
              subtitle: const Text('减少此类内容', style: TextStyle(fontSize: 11.5)),
              onTap: () {
                Navigator.of(sheetCtx).pop();
                _more(context, v, widget.controller);
              },
            ),
          ]),
        ),
      ),
    );
  }

  void _more(BuildContext context, VideoItem v, FeedController c) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.thumb_down_alt_outlined),
              title: const Text('不感兴趣'),
              subtitle: const Text('减少此类内容推荐'),
              onTap: () {
                Navigator.pop(sheetCtx);
                c.notInterested(v);
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('已减少类似推荐')));
              },
            ),
            ListTile(
              leading: const Icon(Icons.speed),
              title: const Text('倍速播放'),
              subtitle: const Text('1.0× / 1.5× / 2.0×'),
              onTap: () => Navigator.pop(sheetCtx),
            ),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('举报'),
              onTap: () => Navigator.pop(sheetCtx),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareTarget extends StatelessWidget {
  const _ShareTarget({required this.icon, required this.label, this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.surfaceHigh,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style:
                const TextStyle(color: AppColors.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

String _friendly(String? err) {
  if (err == null) return '这里还没有内容，去推荐看看吧';
  if (err.contains('404')) return '关注流需要登录后才有内容';
  if (err.contains('被抖音拒绝')) return '抖音拒绝了这次请求，稍后重试';
  if (err.contains('网络连接失败')) return '网络不太好，检查一下连接';
  if (err.contains('cookie')) return '还在准备中，等两秒再试';
  return err;
}

class _FeedEmpty extends StatelessWidget {
  const _FeedEmpty({required this.text, required this.onRetry});

  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.videocam_off_outlined,
            color: Colors.white38,
            size: 46,
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontSize: 13),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(onPressed: onRetry, child: const Text('重新加载')),
        ],
      ),
    );
  }
}
