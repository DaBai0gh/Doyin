import '../../widgets/app_icon.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/user.dart';
import '../../data/models/video.dart';
import '../../state/auth_state.dart';
import '../../widgets/avatar.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/login_pages.dart';
import '../../widgets/traces_loader.dart';
import '../search/video_detail_page.dart';
import '../settings/settings_page.dart';
import 'edit_profile_page.dart';
import 'local_list_page.dart';
import 'user_list_page.dart';

class MePage extends StatefulWidget {
  const MePage({super.key});

  @override
  State<MePage> createState() => _MePageState();
}

class _MePageState extends State<MePage> {
  User? _user;
  String? _error;
  bool _asked = false;
  bool _profileLoading = false;
  int _generation = 0;
  UserFeedTab _tab = UserFeedTab.post;
  final Map<UserFeedTab, List<VideoItem>> _videos = {};
  final Map<UserFeedTab, String?> _cursors = {};
  final Map<UserFeedTab, bool> _more = {};
  final Map<UserFeedTab, String> _tabErrors = {};
  final Set<UserFeedTab> _loadingTabs = {};
  final ScrollController _scroll = ScrollController();

  static const _tabs = [
    (UserFeedTab.post, '作品'),
    (UserFeedTab.private, '私密'),
    (UserFeedTab.liked, '喜欢'),
    (UserFeedTab.collect, '收藏'),
  ];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.hasClients &&
          _scroll.position.extentAfter < 400 &&
          (_videos[_tab]?.isNotEmpty ?? false)) {
        _loadVideos(more: true);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final loggedIn = context.watch<AuthState>().loggedIn;
    if (loggedIn && !_asked) {
      _asked = true;
      _load();
    } else if (!loggedIn && _asked) {
      _asked = false;
      _generation++;
      _user = null;
      _videos.clear();
      _cursors.clear();
      _more.clear();
      _tabErrors.clear();
      _loadingTabs.clear();
      _profileLoading = false;
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_profileLoading) return;
    final generation = _generation;
    final api = context.read<DouyinApi>();
    setState(() {
      _profileLoading = true;
      _error = null;
    });
    try {
      final user = await api.me().timeout(const Duration(seconds: 20));
      if (!mounted || generation != _generation) return;
      setState(() => _user = user);
      await _loadVideos();
    } on TimeoutException {
      if (mounted && generation == _generation) {
        setState(() => _error = '资料加载时间较长，请检查网络后重试。');
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = '账号资料加载失败，请重试或重新登录。');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _profileLoading = false);
      }
    }
  }

  Future<void> _loadVideos({bool more = false}) async {
    final user = _user;
    final tab = _tab;
    if (user == null || _loadingTabs.contains(tab)) return;
    if (more && !(_more[tab] ?? true)) return;
    final api = context.read<DouyinApi>();
    final generation = _generation;
    setState(() {
      _loadingTabs.add(tab);
      _tabErrors.remove(tab);
    });
    try {
      final page = await api
          .userVideos(user.uid, tab: tab, cursor: more ? _cursors[tab] : null)
          .timeout(const Duration(seconds: 20));
      if (!mounted || generation != _generation) return;
      setState(() {
        final items = _videos.putIfAbsent(tab, () => []);
        if (!more) items.clear();
        final ids = items.map((e) => e.id).toSet();
        items.addAll(page.items.where((e) => ids.add(e.id)));
        _cursors[tab] = page.cursor;
        _more[tab] = page.hasMore;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _tabErrors[tab] = '内容加载失败，点一下重试。');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loadingTabs.remove(tab));
      }
    }
  }

  void _setTab(UserFeedTab tab) {
    if (_tab == tab) return;
    setState(() => _tab = tab);
    if (!_videos.containsKey(tab)) _loadVideos();
  }

  Future<void> _editProfile() async {
    final user = _user;
    if (user == null) return;
    final saved = await Navigator.of(context).push<bool>(
        MaterialPageRoute(builder: (_) => EditProfilePage(user: user)));
    if (saved == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    if (!auth.ready) {
      return const ColoredBox(
          color: AppColors.bg, child: Center(child: TracesLoader(size: 110)));
    }
    if (!auth.loggedIn) return const MeLoginPage();
    final user = _user;
    final items = _videos[_tab] ?? const <VideoItem>[];
    final tabLoading = _loadingTabs.contains(_tab);
    final tabError = _tabErrors[_tab];
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('我',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: '编辑资料',
            icon: const AppIcon(AppIcons.edit_outlined),
            onPressed: user == null ? null : _editProfile,
          ),
          IconButton(
            tooltip: '设置',
            icon: const AppIcon(AppIcons.settings_outlined),
            onPressed: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const SettingsPage())),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: user == null
          ? _ProfileStatus(
              loading: _profileLoading,
              text: _error ?? '正在加载账号资料',
              onRetry: _load,
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Avatar(url: user.avatar, size: 80),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(user.nickname,
                                        style: const TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.w700)),
                                    if (user.uniqueId?.isNotEmpty ?? false) ...[
                                      const SizedBox(height: 6),
                                      Text('抖音号：${user.uniqueId}',
                                          style: const TextStyle(
                                              fontSize: 13,
                                              color: AppColors.textSecondary)),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              _ProfileStat(
                                value: Fmt.count(user.followingCount),
                                label: '关注',
                                onTap: () =>
                                    _openUsers(user, UserListMode.following),
                              ),
                              _ProfileStat(
                                value: Fmt.count(user.followerCount),
                                label: '粉丝',
                                onTap: () =>
                                    _openUsers(user, UserListMode.followers),
                              ),
                              _ProfileStat(
                                  value: Fmt.count(user.likeCount),
                                  label: '获赞'),
                            ],
                          ),
                          if (user.signature.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Text(user.signature,
                                style: const TextStyle(
                                    fontSize: 14,
                                    height: 1.45,
                                    color: AppColors.textSecondary)),
                          ],
                          const SizedBox(height: 24),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _ProfileShortcut(
                                icon: AppIcons.history,
                                label: '观看历史',
                                onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) => const LocalListPage(
                                            drafts: false))),
                              ),
                              _ProfileShortcut(
                                icon: AppIcons.drafts_outlined,
                                label: '草稿箱',
                                onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const LocalListPage(drafts: true))),
                              ),
                              _ProfileShortcut(
                                icon: AppIcons.bookmark_border,
                                label: '我的收藏',
                                onTap: () => _setTab(UserFeedTab.collect),
                              ),
                            ],
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 16),
                            Text(_error!,
                                style: const TextStyle(
                                    fontSize: 14,
                                    color: AppColors.textSecondary)),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      // 胶囊选中态：高 34、左右 14、圆角 999；未选中无底色
                      child: Row(
                        children: [
                          for (var i = 0; i < _tabs.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            _ProfileTabPill(
                              label: _tabs[i].$2,
                              selected: _tab == _tabs[i].$1,
                              onTap: () => _setTab(_tabs[i].$1),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                  if (items.isEmpty)
                    SliverToBoxAdapter(
                      child: _ProfileStatus(
                        loading: tabLoading,
                        text: tabError ?? '这里暂无可显示的内容',
                        onRetry: () => _loadVideos(),
                        compact: true,
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      sliver: SliverLayoutBuilder(
                        builder: (context, constraints) => SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount:
                                constraints.crossAxisExtent > 600 ? 4 : 3,
                            crossAxisSpacing: 4,
                            mainAxisSpacing: 4,
                            childAspectRatio: .72,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => _ProfileVideo(
                              video: items[i],
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                    builder: (_) => VideoDetailPage(
                                        videos: List<VideoItem>.of(items),
                                        initialIndex: i)),
                              ),
                            ),
                            childCount: items.length,
                          ),
                        ),
                      ),
                    ),
                  if (items.isNotEmpty && tabLoading)
                    const SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(child: TracesLoader(size: 72)),
                      ),
                    ),
                  if (items.isNotEmpty && tabError != null)
                    SliverToBoxAdapter(
                      child: TextButton(
                        onPressed: () => _loadVideos(more: true),
                        child: Text(tabError),
                      ),
                    ),
                  SliverToBoxAdapter(
                      child: SizedBox(
                          height: 110 + MediaQuery.paddingOf(context).bottom)),
                ],
              ),
            ),
    );
  }

  void _openUsers(User user, UserListMode mode) =>
      Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => UserListPage(uid: user.uid, mode: mode)));
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label, this.onTap});
  final String value;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(label,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ),
      );
}

class _ProfileShortcut extends StatelessWidget {
  const _ProfileShortcut(
      {required this.icon, required this.label, required this.onTap});
  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextButton.icon(
        style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            backgroundColor: Theme.of(context).colorScheme.surface,
            minimumSize: const Size(44, 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12)),
        onPressed: onTap,
        icon: AppIcon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontSize: 13)),
      );
}

class _ProfileStatus extends StatelessWidget {
  const _ProfileStatus({
    required this.loading,
    required this.text,
    required this.onRetry,
    this.compact = false,
  });
  final bool loading;
  final String text;
  final VoidCallback onRetry;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (loading)
            const TracesLoader(size: 36)
          else
            const AppIcon(AppIcons.videocam_outlined,
                size: 48, color: AppColors.textSecondary),
          const SizedBox(height: 16),
          Text(
            loading ? '正在加载' : text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: loading ? 13 : 17,
              height: 1.4,
              fontWeight: loading ? FontWeight.w500 : FontWeight.w600,
              color: loading ? const Color(0xFF8A8A93) : AppColors.textPrimary,
            ),
          ),
          if (!loading) ...[
            const SizedBox(height: 12),
            Text(
              '下拉或点下面的按钮重试',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: Color(0xFF8A8A93),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 44,
              child: FilledButton(
                onPressed: onRetry,
                child: const Text('重新加载'),
              ),
            ),
          ],
        ],
      ),
    );
    return compact
        ? content
        : Center(child: SingleChildScrollView(child: content));
  }
}

class _ProfileVideo extends StatelessWidget {
  const _ProfileVideo({required this.video, required this.onTap});
  final VideoItem video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        label: video.desc.isEmpty ? '播放作品' : '播放 ${video.desc}',
        button: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CoverImage(url: video.cover),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.center,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Colors.black87]),
                  ),
                ),
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: Row(
                    children: [
                      const AppIcon(AppIcons.favorite_border,
                          size: 14, color: Colors.white),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(Fmt.count(video.diggCount),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

/// 作品 / 私密 / 喜欢 / 收藏 的胶囊 Tab。
/// 选中：实色胶囊 + w600；未选中：透明底 + w500。
class _ProfileTabPill extends StatelessWidget {
  const _ProfileTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? Theme.of(context).colorScheme.onSurface.withOpacity(.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              height: 1.2,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? Theme.of(context).colorScheme.onSurface
                  : Theme.of(context).colorScheme.onSurface.withOpacity(.7),
            ),
          ),
        ),
      ),
    );
  }
}
