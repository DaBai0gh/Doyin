import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/user.dart';
import '../../data/models/video.dart';
import '../../state/profile_controller.dart';
import '../../widgets/avatar.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_more.dart';
import '../search/video_detail_page.dart';
import 'edit_profile_page.dart';
import 'user_list_page.dart';

/// 他人主页 / 我的主页通用
class UserProfilePage extends StatelessWidget {
  const UserProfilePage({super.key, required this.uid, this.showBack = true});

  final String uid;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => ProfileController(api: ctx.read<DouyinApi>(), uid: uid)
        ..loadProfile()
        ..loadTab(),
      child: _ProfileBody(showBack: showBack),
    );
  }
}

class _ProfileBody extends StatefulWidget {
  const _ProfileBody({required this.showBack});

  final bool showBack;

  @override
  State<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends State<_ProfileBody> {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final c = context.read<ProfileController>();
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) {
        c.loadTab(more: true);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ProfileController>();
    final u = c.user;

    return Scaffold(
      body: u == null
          ? const Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white38,
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: () async {
                await c.loadProfile();
                await c.loadTab();
              },
              child: CustomScrollView(
                controller: _scroll,
                slivers: [
                  SliverAppBar(
                    expandedHeight: 160,
                    pinned: true,
                    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                    automaticallyImplyLeading: widget.showBack,
                    leading: widget.showBack
                        ? IconButton(
                            icon: const AppIcon(
                              AppIcons.arrow_back_ios_new,
                              size: 18,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                          )
                        : null,
                    actions: [
                      if (!widget.showBack)
                        IconButton(
                          icon: const AppIcon(AppIcons.edit_outlined, size: 20),
                          tooltip: '编辑资料',
                          onPressed: () async {
                            final saved =
                                await Navigator.of(context).push<bool>(
                              MaterialPageRoute(
                                builder: (_) => EditProfilePage(user: u),
                              ),
                            );
                            if (saved == true) c.loadProfile();
                          },
                        ),
                      const IconButton(
                        icon: AppIcon(AppIcons.ios_share, size: 20),
                        onPressed: null,
                      ),
                      const IconButton(
                        icon: AppIcon(AppIcons.more_horiz),
                        onPressed: null,
                      ),
                    ],
                    flexibleSpace: FlexibleSpaceBar(
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          CoverImage(url: u.avatar),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.black38,
                                  Theme.of(context).scaffoldBackgroundColor
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Transform.translate(
                                offset: const Offset(0, -10),
                                child: Avatar(
                                  url: u.avatar,
                                  size: 76,
                                  borderWidth: 2,
                                  borderColor: AppColors.bg,
                                ),
                              ),
                              const Spacer(),
                              _FollowButton(user: u, onTap: c.toggleFollow),
                            ],
                          ),
                          Transform.translate(
                            offset: const Offset(0, -4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  u.nickname,
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                _Stats(
                                  user: u,
                                  onFollowing: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => UserListPage(
                                        uid: u.uid,
                                        mode: UserListMode.following,
                                      ),
                                    ),
                                  ),
                                  onFollowers: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => UserListPage(
                                        uid: u.uid,
                                        mode: UserListMode.followers,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  u.signature,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPersistentHeader(
                    pinned: true,
                    delegate: _TabDelegate(tab: c.tab, onTap: c.setTab),
                  ),
                  if (c.tabLoading && c.currentList.isEmpty)
                    const SliverToBoxAdapter(child: LoadingMore(height: 120))
                  else if (c.currentList.isEmpty)
                    const SliverToBoxAdapter(
                      child: SizedBox(
                        height: 220,
                        child: EmptyState(
                          icon: AppIcons.videocam_off_outlined,
                          text: '这里还没有作品',
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.all(1),
                      sliver: SliverGrid(
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 1.5,
                          crossAxisSpacing: 1.5,
                          childAspectRatio: 0.75,
                        ),
                        delegate: SliverChildBuilderDelegate((context, i) {
                          final v = c.currentList[i];
                          return _GridTile(
                            video: v,
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => VideoDetailPage(
                                    videos: c.currentList,
                                    initialIndex: i,
                                  ),
                                ),
                              );
                            },
                          );
                        }, childCount: c.currentList.length),
                      ),
                    ),
                  if (c.hasMore && c.currentList.isNotEmpty)
                    const SliverToBoxAdapter(child: LoadingMore()),
                  SliverToBoxAdapter(
                      child: SizedBox(
                          height: 30 + MediaQuery.paddingOf(context).bottom)),
                ],
              ),
            ),
    );
  }
}

class _FollowButton extends StatelessWidget {
  const _FollowButton({required this.user, required this.onTap});

  final User user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: user.isFollowing
              ? Theme.of(context).colorScheme.surfaceContainerHighest
              : Theme.of(context).colorScheme.primary,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          user.isFollowing ? '已关注' : '关注',
          style: TextStyle(
            color: user.isFollowing
                ? Theme.of(context).colorScheme.onSurface
                : Theme.of(context).colorScheme.onPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  const _Stats({required this.user, this.onFollowing, this.onFollowers});

  final User user;
  final VoidCallback? onFollowing;
  final VoidCallback? onFollowers;

  @override
  Widget build(BuildContext context) {
    Widget item(String n, String label, {VoidCallback? onTap}) =>
        GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Row(
              children: [
                Text(
                  n,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
        );

    return Row(
      children: [
        item(Fmt.count(user.followingCount), '关注', onTap: onFollowing),
        item(Fmt.count(user.followerCount), '粉丝', onTap: onFollowers),
        item(Fmt.count(user.likeCount), '获赞'),
      ],
    );
  }
}

class _TabDelegate extends SliverPersistentHeaderDelegate {
  _TabDelegate({required this.tab, required this.onTap});

  final UserFeedTab tab;
  final ValueChanged<UserFeedTab> onTap;

  static const _items = [
    (UserFeedTab.post, '作品'),
    (UserFeedTab.private, '私密'),
    (UserFeedTab.liked, '喜欢'),
    (UserFeedTab.collect, '收藏'),
  ];

  @override
  double get minExtent => 46;
  @override
  double get maxExtent => 46;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: _items.map((e) {
          final selected = tab == e.$1;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(e.$1),
            child: SizedBox(
              height: 46,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    e.$2,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                      color: selected
                          ? AppColors.textPrimary
                          : AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Container(
                    width: selected ? 18 : 0,
                    height: 2,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _TabDelegate old) => old.tab != tab;
}

class _GridTile extends StatelessWidget {
  const _GridTile({required this.video, required this.onTap});

  final VideoItem video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CoverImage(url: video.cover),
          Positioned(
            right: 5,
            bottom: 5,
            child: Row(
              children: [
                const AppIcon(AppIcons.play_arrow,
                    size: 13, color: Colors.white),
                Text(
                  Fmt.count(video.playCount),
                  style: const TextStyle(fontSize: 11, color: Colors.white),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
