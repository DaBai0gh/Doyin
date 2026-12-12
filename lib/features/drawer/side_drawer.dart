import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/user.dart';
import '../../widgets/avatar.dart';
import '../auth/douyin_login_page.dart';

import '../live/live_page.dart';
import '../scan/qr_scan_page.dart';
import '../profile/collection_page.dart';
import '../profile/local_list_page.dart';
import '../profile/user_list_page.dart';
import '../settings/settings_page.dart';
import '../../state/auth_state.dart';
import '../profile/user_profile_page.dart';

/// 打开左侧抽屉
Future<void> showSideDrawer(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭侧边栏',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, __, ___) => const _SideDrawer(),
    transitionBuilder: (_, anim, __, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return SlideTransition(
        position: Tween(
          begin: const Offset(-1, 0),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      );
    },
  );
}

class _SideDrawer extends StatelessWidget {
  const _SideDrawer();

  @override
  Widget build(BuildContext context) {
    final api = context.read<DouyinApi>();
    final w = (MediaQuery.of(context).size.width * 0.84).clamp(0.0, 400.0);

    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SizedBox(
          width: w,
          height: double.infinity,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 标题与关闭按钮共用一条 48 高的轴，基线才对得上
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
                  child: SizedBox(
                    height: 48,
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Traces',
                            style: TextStyle(
                              fontSize: 22,
                              height: 1.2,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 44,
                          height: 44,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            tooltip: '关闭抽屉',
                            icon: const AppIcon(
                              AppIcons.close,
                              size: 20,
                              color: AppColors.textSecondary,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: FutureBuilder<User>(
                    future: api.me(),
                    builder: (context, snap) {
                      final u = snap.data;
                      return ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        children: [
                          if (!context.watch<AuthState>().loggedIn)
                            _LoginCard(
                              onTap: () => _push(
                                context,
                                const DouyinLoginPage(),
                              ),
                            )
                          else if (u != null)
                            _MeCard(
                              user: u,
                              onTap: () {
                                Navigator.of(context).pop();
                                Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => UserProfilePage(uid: u.uid),
                                  ),
                                );
                              },
                            ),
                          const SizedBox(height: 12),
                          _Item(
                            icon: AppIcons.live_tv_outlined,
                            text: '直播',
                            onTap: () => _push(context, const LivePage()),
                          ),
                          _Item(
                            icon: AppIcons.star_border,
                            text: '我的收藏',
                            onTap: () => _push(context, const CollectionPage()),
                          ),
                          _Item(
                            icon: AppIcons.history,
                            text: '观看历史',
                            onTap: () => _push(
                                context, const LocalListPage(drafts: false)),
                          ),
                          _Item(
                            icon: AppIcons.edit_note,
                            text: '草稿箱',
                            onTap: () => _push(
                                context, const LocalListPage(drafts: true)),
                          ),
                          _Item(
                            icon: AppIcons.qr_code_2,
                            text: '扫一扫',
                            onTap: () => _push(context, const QrScanPage()),
                          ),
                          _Item(
                            icon: AppIcons.people_outline,
                            text: '关注 / 粉丝',
                            onTap: () => _push(
                              context,
                              UserListPage(
                                  uid: u?.uid ?? '',
                                  mode: UserListMode.following),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Divider(indent: 20, endIndent: 20, height: 1),
                          _Item(
                            icon: AppIcons.settings_outlined,
                            text: '设置',
                            onTap: () => _push(context, const SettingsPage()),
                          ),
                          const SizedBox(height: 24),
                          const Center(
                            child: Text(
                              '${Const.appName} v1.0.0 · 第三方客户端',
                              style: TextStyle(
                                color: AppColors.textTertiary,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MeCard extends StatelessWidget {
  const _MeCard({required this.user, required this.onTap});

  final User user;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Avatar(url: user.avatar, size: 46),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${Fmt.count(user.followerCount)} 粉丝 · ${Fmt.count(user.likeCount)} 获赞',
                    style: const TextStyle(
                      color: AppColors.textTertiary,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            const AppIcon(AppIcons.chevron_right,
                color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}

void _push(BuildContext context, Widget page) {
  Navigator.of(context).pop();
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
}

class _Item extends StatelessWidget {
  const _Item({required this.icon, required this.text, this.onTap});

  final String icon;
  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ??
          () {
            final messenger = ScaffoldMessenger.of(context);
            Navigator.of(context).maybePop();
            messenger.showSnackBar(
              SnackBar(
                content: Text('$text 功能开发中'),
                duration: const Duration(milliseconds: 900),
              ),
            );
          },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              AppIcon(icon, size: 22, color: AppColors.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    height: 1.2,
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

class _LoginCard extends StatelessWidget {
  const _LoginCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.06),
                border: Border.all(color: Colors.white.withOpacity(0.12)),
              ),
              child:
                  const AppIcon(AppIcons.person_outline, color: Colors.white38),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('未登录',
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  SizedBox(height: 3),
                  Text('点击登录抖音',
                      style: TextStyle(
                          fontSize: 11.5, color: AppColors.textTertiary)),
                ],
              ),
            ),
            const AppIcon(AppIcons.chevron_right,
                color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
