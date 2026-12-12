import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/search.dart';
import '../../data/models/user.dart';
import '../../data/models/video.dart';
import '../../state/search_controller.dart';
import '../../widgets/avatar.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../auth/douyin_login_page.dart';
import '../profile/user_profile_page.dart';
import 'video_detail_page.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) =>
          DiscoverController(api: ctx.read<DouyinApi>())..loadHot(),
      child: const _SearchBody(),
    );
  }
}

class _SearchBody extends StatefulWidget {
  const _SearchBody();

  @override
  State<_SearchBody> createState() => _SearchBodyState();
}

class _SearchBodyState extends State<_SearchBody> {
  final TextEditingController _input = TextEditingController();
  final FocusNode _focus = FocusNode();
  bool _editing = false;

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(String v) {
    _focus.unfocus();
    setState(() => _editing = false);
    context.read<DiscoverController>().search(v);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<DiscoverController>();
    final showSuggest = _editing && c.suggests.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const AppIcon(AppIcons.arrow_back_ios_new, size: 18),
          onPressed: () => Navigator.of(context).pop(),
        ),
        titleSpacing: 0,
        title: Container(
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.onSurface.withOpacity(.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: TextField(
            controller: _input,
            focusNode: _focus,
            autofocus: false,
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface, fontSize: 15),
            textInputAction: TextInputAction.search,
            onChanged: (v) {
              setState(() => _editing = true);
              c.onInput(v);
            },
            onSubmitted: _submit,
            decoration: const InputDecoration(
              hintText: '搜视频、用户、商品',
              prefixIcon: Padding(
                padding: const EdgeInsets.only(left: 12, right: 8),
                child: AppIcon(
                  AppIcons.search,
                  size: 16,
                  color: AppColors.textTertiary,
                ),
              ),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 36, minHeight: 36),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => _submit(_input.text),
            child: const Text(
              '搜索',
              style: TextStyle(color: AppColors.douyinRed),
            ),
          ),
        ],
      ),
      body: showSuggest
          ? _SuggestList(
              items: c.suggests,
              onPick: (w) {
                _input.text = w;
                _submit(w);
              },
            )
          : c.keyword.isEmpty
              ? _Discover(
                  c: c,
                  onPick: (w) {
                    _input.text = w;
                    _submit(w);
                  },
                )
              : _Results(c: c),
    );
  }
}

class _SuggestList extends StatelessWidget {
  const _SuggestList({required this.items, required this.onPick});

  final List<SuggestItem> items;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: items.length,
      separatorBuilder: (_, __) => const Divider(height: 0.5, indent: 16),
      itemBuilder: (context, i) {
        final s = items[i];
        return ListTile(
          dense: true,
          leading: const AppIcon(
            AppIcons.search,
            size: 18,
            color: AppColors.textTertiary,
          ),
          title: Text(s.word, style: const TextStyle(fontSize: 14)),
          onTap: () => onPick(s.word),
        );
      },
    );
  }
}

class _Discover extends StatelessWidget {
  const _Discover({required this.c, required this.onPick});

  final DiscoverController c;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (c.history.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                  child: Text(
                '搜索历史',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              )),
              IconButton(
                tooltip: '清空搜索历史',
                icon: const AppIcon(
                  AppIcons.delete_outline,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
                onPressed: () {
                  c.history.clear();
                  c.clear();
                },
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: c.history
                .map((w) => _Chip(text: w, onTap: () => onPick(w)))
                .toList(),
          ),
          const SizedBox(height: 20),
        ],
        const Row(
          children: [
            AppIcon(
              AppIcons.local_fire_department,
              size: 18,
              color: AppColors.douyinRed,
            ),
            SizedBox(width: 6),
            Text(
              '抖音热榜',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (c.loadingHot && c.hot.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white24,
                ),
              ),
            ),
          )
        else
          ...c.hot.map((h) => _HotRow(item: h, onTap: () => onPick(h.word))),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.text, required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          text,
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
      ),
    );
  }
}

class _HotRow extends StatelessWidget {
  const _HotRow({required this.item, required this.onTap});

  final HotBoardItem item;
  final VoidCallback onTap;

  Color get _rankColor {
    if (item.rank == 1) return AppColors.douyinRed;
    if (item.rank == 2) return const Color(0xFFFF7A45);
    if (item.rank == 3) return AppColors.warning;
    return AppColors.textTertiary;
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            SizedBox(
              width: 26,
              child: Text(
                '${item.rank}',
                style: TextStyle(
                  color: _rankColor,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Expanded(
              child: Text(
                item.word,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            if (item.tag != null)
              Container(
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.douyinRed.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: Text(
                  item.tag!,
                  style: const TextStyle(
                    color: AppColors.douyinRed,
                    fontSize: 10,
                  ),
                ),
              ),
            Text(
              Fmt.count(item.heat),
              style: const TextStyle(
                color: AppColors.textTertiary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.c});

  final DiscoverController c;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            _ResultTab(
              text: '视频',
              selected: c.tab == SearchTab.video,
              onTap: () => c.setTab(SearchTab.video),
            ),
            _ResultTab(
              text: '用户',
              selected: c.tab == SearchTab.user,
              onTap: () => c.setTab(SearchTab.user),
            ),
          ],
        ),
        const Divider(height: 0.5),
        if (c.needLogin)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: AppColors.surfaceHigh,
            child: Row(
              children: [
                const AppIcon(AppIcons.info_outline,
                    size: 15, color: AppColors.textTertiary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    '未登录只在推荐流里搜；登录后可搜全站',
                    style:
                        TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DouyinLoginPage()),
                  ),
                  child: const Text('登录', style: TextStyle(fontSize: 12.5)),
                ),
              ],
            ),
          ),
        Expanded(
          child: c.searching && c.videos.isEmpty && c.users.isEmpty
              ? const Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white38,
                    ),
                  ),
                )
              : c.tab == SearchTab.video
                  ? _VideoResults(c: c)
                  : _UserResults(c: c),
        ),
      ],
    );
  }
}

class _ResultTab extends StatelessWidget {
  const _ResultTab({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Center(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 15,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color:
                    selected ? AppColors.textPrimary : AppColors.textTertiary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VideoResults extends StatelessWidget {
  const _VideoResults({required this.c});

  final DiscoverController c;

  @override
  Widget build(BuildContext context) {
    if (c.videos.isEmpty) {
      return const EmptyState(text: '没有找到相关视频');
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        childAspectRatio: 0.72,
      ),
      itemCount: c.videos.length,
      itemBuilder: (context, i) {
        final v = c.videos[i];
        return _VideoTile(
          video: v,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  VideoDetailPage(videos: c.videos, initialIndex: i),
            ),
          ),
        );
      },
    );
  }
}

class _VideoTile extends StatelessWidget {
  const _VideoTile({required this.video, required this.onTap});

  final VideoItem video;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CoverImage(url: video.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black54],
                  stops: [0.55, 1],
                ),
              ),
            ),
            Positioned(
              left: 6,
              right: 6,
              bottom: 6,
              child: Text(
                video.desc,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11.5, height: 1.3),
              ),
            ),
            Positioned(
              right: 6,
              top: 6,
              child: Row(
                children: [
                  const AppIcon(AppIcons.play_arrow,
                      size: 12, color: Colors.white),
                  Text(
                    Fmt.count(video.playCount),
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserResults extends StatelessWidget {
  const _UserResults({required this.c});

  final DiscoverController c;

  @override
  Widget build(BuildContext context) {
    if (c.users.isEmpty) return const EmptyState(text: '没有找到相关用户');
    return ListView.separated(
      itemCount: c.users.length,
      separatorBuilder: (_, __) =>
          const Divider(height: 0.5, indent: 68, endIndent: 16),
      itemBuilder: (context, i) {
        final u = c.users[i];
        return ListTile(
          leading: Avatar(url: u.avatar, size: 46),
          title: Text(u.nickname, style: const TextStyle(fontSize: 15)),
          subtitle: Text(
            '${Fmt.count(u.followerCount)} 粉丝 · ${u.signature}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
          trailing: _FollowMini(user: u),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => UserProfilePage(uid: u.uid)),
          ),
        );
      },
    );
  }
}

class _FollowMini extends StatelessWidget {
  const _FollowMini({required this.user});

  final User user;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      decoration: BoxDecoration(
        color: user.isFollowing ? AppColors.surfaceHigh : AppColors.douyinRed,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        user.isFollowing ? '已关注' : '关注',
        style: const TextStyle(fontSize: 12.5, color: Colors.white),
      ),
    );
  }
}
