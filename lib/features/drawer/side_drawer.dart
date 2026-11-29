import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/env.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/user.dart';
import '../../widgets/avatar.dart';
import '../auth/douyin_login_page.dart';
import '../common/placeholder_page.dart';
import '../profile/local_list_page.dart';
import '../profile/dop_page.dart';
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
    final w = MediaQuery.of(context).size.width * 0.78;

    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: AppColors.bg,
        child: SizedBox(
          width: w,
          height: double.infinity,
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                  child: Row(
                    children: [
                      const Text(
                        '抖影',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: FutureBuilder<User>(
                    future: api.me(),
                    builder: (context, snap) {
                      final u = snap.data;
                      return ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        children: [
                          if (!context.watch<AuthState>().loggedIn)
                            _LoginCard(
                              onTap: () => _push(
                                context,
                                DouyinLoginPage(bridgeUrl: Env.bridgeBaseUrl),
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
                          const SizedBox(height: 10),
                          _Item(
                            icon: Icons.login_rounded,
                            text: '登录抖音',
                            onTap: () => _push(
                              context,
                              DouyinLoginPage(
                                bridgeUrl: Env.bridgeBaseUrl,
                              ),
                            ),
                          ),
                          const Divider(),
                          _Item(
                            icon: Icons.history,
                            text: '观看历史',
                            onTap: () => _push(
                                context, const LocalListPage(drafts: false)),
                          ),
                          _Item(
                            icon: Icons.edit_note,
                            text: '草稿箱',
                            onTap: () => _push(
                                context, const LocalListPage(drafts: true)),
                          ),
                          _Item(
                            icon: Icons.star_border,
                            text: '收藏',
                            onTap: () => _push(
                              context,
                              const PlaceholderPage(
                                title: '收藏',
                                icon: Icons.star_border,
                                notes: [
                                  '需要登录态：/aweme/v1/web/aweme/collect/list/',
                                  '桥接服务跑起来后把这里换成真实列表即可',
                                ],
                              ),
                            ),
                          ),
                          _Item(
                            icon: Icons.people_outline,
                            text: '关注 / 粉丝',
                            onTap: () => _push(
                              context,
                              UserListPage(
                                  uid: u?.uid ?? '',
                                  mode: UserListMode.following),
                            ),
                          ),
                          const Divider(),
                          _Item(
                            icon: Icons.live_tv_outlined,
                            text: '直播',
                            onTap: () => _push(
                              context,
                              const PlaceholderPage(
                                title: '直播',
                                icon: Icons.live_tv_outlined,
                                notes: [
                                  '需要 flv/m3u8 播放内核（fijkplayer / better_player）',
                                  '拉流地址来自 /webcast/feed，桥接里加一条路由就行',
                                  '送礼、连麦涉及支付与鉴权，建议只做观看',
                                ],
                              ),
                            ),
                          ),
                          _Item(
                            icon: Icons.shopping_bag_outlined,
                            text: '商城',
                            onTap: () => _push(
                              context,
                              const PlaceholderPage(
                                title: '商城',
                                icon: Icons.shopping_bag_outlined,
                                notes: [
                                  '商品与订单走抖店开放平台，是另一套后端',
                                  '需要资质，第三方客户端建议只做外链跳转',
                                ],
                              ),
                            ),
                          ),
                          _Item(
                            icon: Icons.qr_code_scanner,
                            text: '扫一扫',
                            onTap: () => _push(
                              context,
                              const PlaceholderPage(
                                title: '扫一扫',
                                icon: Icons.qr_code_scanner,
                                notes: [
                                  '加 mobile_scanner 依赖即可扫',
                                  '扫到 v.douyin.com 短链后用 /detail 解析',
                                ],
                              ),
                            ),
                          ),
                          _Item(
                            icon: Icons.account_balance_wallet_outlined,
                            text: '我的钱包',
                            trailing: '查看',
                            onTap: () => _push(
                              context,
                              const PlaceholderPage(
                                title: '钱包',
                                icon: Icons.account_balance_wallet_outlined,
                                notes: ['涉及支付与实名，第三方客户端不接'],
                              ),
                            ),
                          ),
                          _Item(
                            icon: Icons.apps,
                            text: '小程序',
                            onTap: () => _push(
                              context,
                              const PlaceholderPage(
                                title: '小程序',
                                icon: Icons.apps,
                                notes: ['需要抖音小程序运行时，无法在第三方壳里复刻'],
                              ),
                            ),
                          ),
                          const Divider(),
                          _Item(
                            icon: Icons.vpn_key_outlined,
                            text: '开放平台授权',
                            onTap: () => _push(context, const DopPage()),
                          ),
                          _Item(
                            icon: Icons.settings_outlined,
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
            const Icon(Icons.chevron_right, color: AppColors.textTertiary),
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
  const _Item(
      {required this.icon, required this.text, this.trailing, this.onTap});

  final IconData icon;
  final String text;
  final String? trailing;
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
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 15,
                ),
              ),
            ),
            if (trailing != null)
              Text(
                trailing!,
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
              child: const Icon(Icons.person_outline, color: Colors.white38),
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
            const Icon(Icons.chevron_right, color: AppColors.textTertiary),
          ],
        ),
      ),
    );
  }
}
