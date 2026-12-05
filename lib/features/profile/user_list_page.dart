import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/user.dart';
import '../../widgets/avatar.dart';
import '../../widgets/empty_state.dart';
import 'user_profile_page.dart';

enum UserListMode { followers, following }

/// 粉丝 / 关注 列表
class UserListPage extends StatefulWidget {
  const UserListPage({super.key, required this.uid, required this.mode});

  final String uid;
  final UserListMode mode;

  @override
  State<UserListPage> createState() => _UserListPageState();
}

class _UserListPageState extends State<UserListPage> {
  final List<User> _users = [];
  bool _loading = true;
  String? _cursor;
  bool _more = true;
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 300)
        _load(more: true);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (!more) setState(() => _loading = true);
    final api = context.read<DouyinApi>();
    try {
      final page = widget.mode == UserListMode.followers
          ? await api.followers(widget.uid, cursor: more ? _cursor : null)
          : await api.following(widget.uid, cursor: more ? _cursor : null);
      setState(() {
        if (!more) _users.clear();
        _users.addAll(page.items);
        _cursor = page.cursor;
        _more = page.hasMore;
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _loading = false;
        _more = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.mode == UserListMode.followers ? '粉丝' : '关注'),
      ),
      body: _loading && _users.isEmpty
          ? const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white38),
              ),
            )
          : _users.isEmpty
              ? const EmptyState(icon: AppIcons.people_outline, text: '这里还没有人')
              : RefreshIndicator(
                  onRefresh: () => _load(),
                  child: ListView.separated(
                    controller: _scroll,
                    itemCount: _users.length + (_more ? 1 : 0),
                    separatorBuilder: (_, __) =>
                        const Divider(height: 0.5, indent: 70),
                    itemBuilder: (context, i) {
                      if (i >= _users.length) {
                        return const Padding(
                          padding: EdgeInsets.all(16),
                          child: Center(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white24),
                            ),
                          ),
                        );
                      }
                      final u = _users[i];
                      return ListTile(
                        leading: Avatar(url: u.avatar, size: 46),
                        title: Text(u.nickname,
                            style: const TextStyle(fontSize: 15)),
                        subtitle: Text(
                          '${Fmt.count(u.followerCount)} 粉丝',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textTertiary),
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 5),
                          decoration: BoxDecoration(
                            color: u.isFollowing
                                ? AppColors.surfaceHigh
                                : AppColors.primary,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            u.isFollowing ? '已关注' : '关注',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: u.isFollowing
                                  ? AppColors.textSecondary
                                  : const Color(0xFF08251A),
                            ),
                          ),
                        ),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => UserProfilePage(uid: u.uid)),
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
