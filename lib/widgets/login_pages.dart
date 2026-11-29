import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';
import '../features/auth/douyin_login_page.dart';

void _openLogin(BuildContext context) => Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DouyinLoginPage()),
    );

/// 「我的」未登录：照抖音个人主页的骨架来——头像位 + 点击登录 + 数据栏 + 四个 tab
class MeLoginPage extends StatelessWidget {
  const MeLoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 顶部标题
            const Padding(
              padding: EdgeInsets.fromLTRB(T.x4, T.x3, T.x4, 0),
              child: Row(
                children: [
                  Icon(Icons.menu, size: 24, color: Colors.white),
                  Spacer(),
                  Text('我的',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  Spacer(),
                  SizedBox(width: 24),
                ],
              ),
            ),
            const SizedBox(height: T.x5),
            // 头像 + 点击登录
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: T.x4),
              child: GestureDetector(
                onTap: () => _openLogin(context),
                behavior: HitTestBehavior.opaque,
                child: Row(
                  children: [
                    Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.08),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.12)),
                      ),
                      child: const Icon(Icons.person,
                          size: 40, color: Colors.white38),
                    ),
                    const SizedBox(width: T.x3),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('点击登录',
                            style: TextStyle(
                                fontSize: 18, fontWeight: FontWeight.w700)),
                        SizedBox(height: 6),
                        Text('登录后看作品、发视频、收消息',
                            style: TextStyle(
                                fontSize: 12, color: AppColors.textTertiary)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: T.x4),
            // 数据栏
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: T.x4),
              child: Row(
                children: [
                  _Stat(num: '0', label: '关注'),
                  _Stat(num: '0', label: '粉丝'),
                  _Stat(num: '0', label: '获赞'),
                ],
              ),
            ),
            const SizedBox(height: T.x3),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: T.x4),
              child: Text('登录后展示简介',
                  style:
                      TextStyle(fontSize: 12.5, color: AppColors.textTertiary)),
            ),
            const SizedBox(height: T.x4),
            // 四个 tab
            Container(
              decoration: const BoxDecoration(
                border: Border(
                  top: BorderSide(color: AppColors.divider, width: 0.6),
                  bottom: BorderSide(color: AppColors.divider, width: 0.6),
                ),
              ),
              child: Row(
                children: ['作品', '私密', '喜欢', '收藏']
                    .map((e) => Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            child: Center(
                              child: Text(e,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: e == '作品'
                                        ? FontWeight.w700
                                        : FontWeight.w400,
                                    color: e == '作品'
                                        ? Colors.white
                                        : AppColors.textTertiary,
                                  )),
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
            // 空态
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.videocam_outlined,
                        size: 46, color: Colors.white.withOpacity(0.16)),
                    const SizedBox(height: 12),
                    const Text('登录后展示你的作品',
                        style: TextStyle(
                            fontSize: 12.5, color: AppColors.textTertiary)),
                    const SizedBox(height: 16),
                    _RedButton(text: '登录抖音', onTap: () => _openLogin(context)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.num, required this.label});
  final String num;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: T.x5),
      child: Row(
        children: [
          Text(num,
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(width: 4),
          Text(label,
              style:
                  const TextStyle(fontSize: 12, color: AppColors.textTertiary)),
        ],
      ),
    );
  }
}

/// 「消息」未登录：照抖音消息页——分类入口 + 底部登录提示
class MessagesLoginPage extends StatelessWidget {
  const MessagesLoginPage({super.key});

  static const _entries = [
    (Icons.favorite_rounded, '互动消息', Color(0xFFFF5A7E)),
    (Icons.person_add_alt_1_rounded, '新粉丝', Color(0xFF25F4EE)),
    (Icons.mode_comment_rounded, '评论和@', Color(0xFF7FB3FF)),
    (Icons.chat_bubble_rounded, '私信', Color(0xFFFFB020)),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bg,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(T.x4, T.x3, T.x4, T.x2),
              child: Text('消息',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            ),
            // 分类卡片
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: T.x4),
              child: Row(
                children: _entries
                    .map((e) => Expanded(
                          child: GestureDetector(
                            onTap: () => _openLogin(context),
                            behavior: HitTestBehavior.opaque,
                            child: Column(
                              children: [
                                Container(
                                  width: 50,
                                  height: 50,
                                  decoration: BoxDecoration(
                                    color: e.$3.withOpacity(0.14),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Icon(e.$1, size: 24, color: e.$3),
                                ),
                                const SizedBox(height: 6),
                                Text(e.$2,
                                    style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: T.x5),
            const Divider(height: 0.6),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.06),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.1)),
                      ),
                      child: const Icon(Icons.chat_bubble_outline,
                          size: 30, color: Colors.white38),
                    ),
                    const SizedBox(height: 16),
                    const Text('登录后查看消息',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    const Text('私信、评论、点赞都在这儿',
                        style: TextStyle(
                            fontSize: 12, color: AppColors.textTertiary)),
                    const SizedBox(height: 20),
                    _RedButton(text: '登录抖音', onTap: () => _openLogin(context)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RedButton extends StatelessWidget {
  const _RedButton({required this.text, required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 190,
        height: 42,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFF2C55), Color(0xFFFF5A7E)],
          ),
          borderRadius: BorderRadius.circular(21),
          boxShadow: [
            BoxShadow(
              color: AppColors.douyinRed.withOpacity(0.32),
              blurRadius: 16,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: Text(text,
            style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: Colors.white)),
      ),
    );
  }
}
