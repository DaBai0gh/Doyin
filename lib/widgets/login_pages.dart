import 'app_icon.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../features/auth/douyin_login_page.dart';
import '../features/profile/local_list_page.dart';
import '../features/settings/settings_page.dart';

void _openLogin(BuildContext context) => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DouyinLoginPage()),
    );

/// 未登录展示缺失状态，不把未知的账号统计写成 0。
class MeLoginPage extends StatelessWidget {
  const MeLoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('我',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: '设置',
            icon: const AppIcon(AppIcons.settings_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsPage()),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Semantics(
                label: '登录抖音账号',
                button: true,
                child: InkWell(
                  onTap: () => _openLogin(context),
                  borderRadius: BorderRadius.circular(44),
                  child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surface,
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: const AppIcon(AppIcons.person_outline,
                        size: 36, color: AppColors.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('还未登录',
                        style: TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w700)),
                    SizedBox(height: 6),
                    Text('登录后查看你的作品和收藏',
                        style: TextStyle(
                            fontSize: 14,
                            height: 1.5,
                            color: AppColors.textSecondary)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
          const Row(
            children: [
              _UnknownStat(label: '关注'),
              _UnknownStat(label: '粉丝'),
              _UnknownStat(label: '获赞'),
            ],
          ),
          const SizedBox(height: 24),
          _LoginButton(onPressed: () => _openLogin(context)),
          const SizedBox(height: 28),
          const Divider(height: 1),
          const SizedBox(height: 20),
          const Text('本地记录',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          _LocalRow(
            icon: AppIcons.history,
            title: '观看历史',
            subtitle: '无需登录，也能找到看过的视频',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const LocalListPage(drafts: false))),
          ),
          _LocalRow(
            icon: AppIcons.drafts_outlined,
            title: '草稿箱',
            subtitle: '保存在这台设备上的草稿',
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const LocalListPage(drafts: true))),
          ),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('先看视频，再决定',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                SizedBox(height: 8),
                Text('推荐视频无需登录。点赞、关注和账号内容在登录后使用。',
                    style: TextStyle(
                        fontSize: 14,
                        height: 1.6,
                        color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UnknownStat extends StatelessWidget {
  const _UnknownStat({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Semantics(
          label: '$label，登录后显示',
          excludeSemantics: true,
          child: Column(
            children: [
              const Text('—',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(label,
                  style: const TextStyle(
                      fontSize: 14, color: AppColors.textSecondary)),
            ],
          ),
        ),
      );
}

class _LocalRow extends StatelessWidget {
  const _LocalRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final String icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        leading: AppIcon(icon, color: AppColors.textSecondary),
        title: Text(title, style: const TextStyle(fontSize: 16)),
        subtitle: Text(subtitle,
            style: const TextStyle(
                fontSize: 13, height: 1.5, color: AppColors.textSecondary)),
        trailing: const AppIcon(AppIcons.chevron_right, size: 20),
        onTap: onTap,
      );
}

class MessagesLoginPage extends StatelessWidget {
  const MessagesLoginPage({super.key});

  @override
  Widget build(BuildContext context) => const _SocialLoginPage(
        title: '消息',
        icon: AppIcons.chat_bubble_outline,
        headline: '你的消息，都在这里',
        detail: '登录后查看私信、评论、点赞和新关注。',
        entries: [
          (AppIcons.chat_bubble_outline, '私信'),
          (AppIcons.favorite_border, '互动'),
          (AppIcons.person_add_outlined, '新关注'),
        ],
      );
}

class FriendsLoginPage extends StatelessWidget {
  const FriendsLoginPage({super.key});

  @override
  Widget build(BuildContext context) => const _SocialLoginPage(
        title: '朋友',
        icon: AppIcons.people_outline,
        headline: '看看关注的人在拍什么',
        detail: '登录抖音后，在这里继续看他们的最新动态。',
        entries: [
          (AppIcons.people_outline, '关注的人'),
          (AppIcons.videocam_outlined, '视频动态'),
          (AppIcons.person_add_outlined, '发现朋友'),
        ],
      );
}

class _SocialLoginPage extends StatelessWidget {
  const _SocialLoginPage({
    required this.title,
    required this.icon,
    required this.headline,
    required this.detail,
    required this.entries,
  });
  final String title;
  final String icon;
  final String headline;
  final String detail;
  final List<(String, String)> entries;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(title,
              style:
                  const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 130)
                      .clamp(0.0, double.infinity)),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: entries
                        .map((entry) => SizedBox(
                              width: 100,
                              child: TextButton(
                                onPressed: () => _openLogin(context),
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.textPrimary,
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 16),
                                  backgroundColor: AppColors.surface,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18)),
                                ),
                                child: Column(
                                  children: [
                                    AppIcon(entry.$1, size: 24),
                                    const SizedBox(height: 10),
                                    Text(entry.$2,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(fontSize: 13)),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Column(
                      children: [
                        AppIcon(icon, size: 48, color: AppColors.textSecondary),
                        const SizedBox(height: 24),
                        Text(headline,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 22, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        Text(detail,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 15,
                                height: 1.6,
                                color: AppColors.textSecondary)),
                        const SizedBox(height: 28),
                        _LoginButton(onPressed: () => _openLogin(context)),
                      ],
                    ),
                  ),
                  const Text('推荐视频无需登录，账号消息在登录后显示。',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: AppColors.textSecondary)),
                ],
              ),
            ),
          ),
        ),
      );
}

class _LoginButton extends StatelessWidget {
  const _LoginButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.douyinRed,
            foregroundColor: Colors.white,
            minimumSize: const Size(44, 52),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
          ),
          onPressed: onPressed,
          child: const Text('登录抖音',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      );
}
