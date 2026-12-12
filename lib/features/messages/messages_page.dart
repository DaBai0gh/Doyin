import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/message.dart';
import '../../state/message_controller.dart';
import '../../widgets/avatar.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/traces_loader.dart';
import '../profile/user_profile_page.dart';
import 'chat_page.dart';

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = context.read<MessageController>();
      if (c.conversations.isEmpty && !c.loading) c.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<MessageController>();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: const Text('消息',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          actions: [
            IconButton(
              tooltip: '刷新消息',
              onPressed: c.loading ? null : c.load,
              icon: const AppIcon(AppIcons.refresh),
            ),
            PopupMenuButton<String>(
              tooltip: '消息选项',
              icon: const AppIcon(AppIcons.more_horiz),
              onSelected: (_) => c.markAllNoticesRead(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'read', child: Text('将互动通知标为已读')),
              ],
            ),
            const SizedBox(width: 8),
          ],
          // 自定义胶囊 Tab：高 34、左右 14、圆角 999，避免 TabBar 默认
          // indicator 被拉成竖椭圆
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(48),
            child: _MessagesTabBar(),
          ),
        ),
        body: TabBarView(
          children: [
            _ConversationList(controller: c),
            _NoticeList(controller: c),
            _FollowList(controller: c),
          ],
        ),
      ),
    );
  }
}

class _MessageEmpty extends StatelessWidget {
  const _MessageEmpty({
    required this.controller,
    required this.icon,
    required this.title,
    required this.detail,
  });
  final MessageController controller;
  final String icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 110),
            children: [
              SizedBox(height: (box.maxHeight * .18).clamp(0.0, 120.0)),
              if (controller.loading)
                const Center(child: TracesLoader(size: 36))
              else ...[
                // 空态规范：图标 48 / 标题 17 w600 / 正文 13 #8A8A93 / 按钮 44
                Center(
                  child:
                      AppIcon(icon, size: 48, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 16),
                Text(
                  controller.conversationError ??
                      controller.noticeError ??
                      title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  detail,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: Color(0xFF8A8A93),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: SizedBox(
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: controller.load,
                      icon: const AppIcon(AppIcons.refresh, size: 18),
                      label: const Text('重新加载'),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
}

class _ConversationList extends StatelessWidget {
  const _ConversationList({required this.controller});
  final MessageController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.conversations.isEmpty) {
      return _MessageEmpty(
        controller: controller,
        icon: AppIcons.chat_bubble_outline,
        title: '暂无可显示的私信',
        detail: '下拉刷新消息。账号会话加载后会显示在这里。',
      );
    }
    return RefreshIndicator(
      onRefresh: controller.load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, 110 + MediaQuery.paddingOf(context).bottom),
        itemCount: controller.conversations.length,
        separatorBuilder: (_, __) => Divider(
            height: 1, indent: 72, color: Theme.of(context).dividerColor),
        itemBuilder: (context, i) {
          final conv = controller.conversations[i];
          return InkWell(
            onTap: () {
              controller.markConversationRead(conv.sessionId);
              Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => ChatPage(conversation: conv)));
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Avatar(url: conv.peer.avatar, size: 54),
                      if (conv.unread > 0)
                        Positioned(
                          right: -4,
                          top: -4,
                          child: Semantics(
                            label: '${conv.unread} 条未读消息',
                            child: Container(
                              constraints: const BoxConstraints(
                                  minWidth: 20, minHeight: 20),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 2),
                              decoration: BoxDecoration(
                                  color: AppColors.douyinRed,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color: AppColors.bg, width: 2)),
                              child: Text(
                                conv.unread > 99 ? '99+' : '${conv.unread}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(conv.peer.nickname,
                            style: TextStyle(
                                fontSize: 17,
                                fontWeight: conv.unread > 0
                                    ? FontWeight.w700
                                    : FontWeight.w500)),
                        const SizedBox(height: 6),
                        Text(conv.lastText,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14,
                                height: 1.5,
                                color: AppColors.textSecondary)),
                        const SizedBox(height: 6),
                        Text(Fmt.timeAgo(conv.updateTime),
                            style: const TextStyle(
                                fontSize: 12, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _NoticeList extends StatelessWidget {
  const _NoticeList({required this.controller});
  final MessageController controller;

  @override
  Widget build(BuildContext context) {
    final items = controller.notices;
    if (items.isEmpty) {
      return _MessageEmpty(
        controller: controller,
        icon: AppIcons.notifications_none,
        title: '暂无可显示的互动',
        detail: '点赞、评论和提及的通知加载后会显示在这里。',
      );
    }
    return RefreshIndicator(
      onRefresh: controller.load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, 110 + MediaQuery.paddingOf(context).bottom),
        itemCount: items.length,
        separatorBuilder: (_, __) => Divider(
            height: 1, indent: 68, color: Theme.of(context).dividerColor),
        itemBuilder: (context, i) {
          final n = items[i];
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 50,
                  height: 50,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(25),
                    onTap: () => _openProfile(context, n.user.uid),
                    child: Semantics(
                      label: '查看 ${n.user.nickname} 的主页',
                      button: true,
                      child: Avatar(url: n.user.avatar, size: 50),
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(n.user.nickname,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 6),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        children: [
                          AppIcon(_iconOf(n.type),
                              size: 16, color: AppColors.textSecondary),
                          Text(_labelOf(n.type),
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.textSecondary)),
                          if (n.unread)
                            const Text('未读',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.douyinCyan)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(n.text,
                          style: const TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: AppColors.textSecondary)),
                      const SizedBox(height: 8),
                      Text(Fmt.timeAgo(n.time),
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary)),
                    ],
                  ),
                ),
                if (n.cover != null && n.cover!.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 48,
                      height: 64,
                      child: CoverImage(url: n.cover!),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  String _iconOf(NoticeType t) => switch (t) {
        NoticeType.like => AppIcons.favorite_border,
        NoticeType.comment => AppIcons.mode_comment_outlined,
        NoticeType.at => AppIcons.alternate_email,
        NoticeType.follow => AppIcons.person_add_outlined,
        NoticeType.system => AppIcons.campaign_outlined,
      };

  String _labelOf(NoticeType t) => switch (t) {
        NoticeType.like => '点赞',
        NoticeType.comment => '评论',
        NoticeType.at => '提及你',
        NoticeType.follow => '关注',
        NoticeType.system => '系统通知',
      };
}

void _openProfile(BuildContext context, String uid) => Navigator.of(context)
    .push(MaterialPageRoute(builder: (_) => UserProfilePage(uid: uid)));

class _FollowList extends StatelessWidget {
  const _FollowList({required this.controller});
  final MessageController controller;

  @override
  Widget build(BuildContext context) {
    final follows =
        controller.notices.where((n) => n.type == NoticeType.follow).toList();
    if (follows.isEmpty) {
      return _MessageEmpty(
        controller: controller,
        icon: AppIcons.person_add_outlined,
        title: '暂无可显示的新关注',
        detail: '新的关注通知加载后会显示在这里。',
      );
    }
    return RefreshIndicator(
      onRefresh: controller.load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
            20, 8, 20, 110 + MediaQuery.paddingOf(context).bottom),
        itemCount: follows.length,
        separatorBuilder: (_, __) => Divider(
            height: 1, indent: 68, color: Theme.of(context).dividerColor),
        itemBuilder: (context, i) {
          final f = follows[i];
          return ListTile(
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            leading: Avatar(url: f.user.avatar, size: 50),
            title: Text(f.user.nickname,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            subtitle: Text('${Fmt.timeAgo(f.time)} · 关注了你',
                style: const TextStyle(
                    fontSize: 13, height: 1.5, color: AppColors.textSecondary)),
            onTap: () => _openProfile(context, f.user.uid),
            trailing: const SizedBox(
              width: 44,
              height: 44,
              child: AppIcon(AppIcons.chevron_right, size: 20),
            ),
          );
        },
      ),
    );
  }
}

/// 消息页三个 Tab 的胶囊样式，跟「我」页保持一致。
class _MessagesTabBar extends StatelessWidget {
  const _MessagesTabBar();

  static const _labels = ['私信', '互动', '新关注'];

  @override
  Widget build(BuildContext context) {
    final controller = DefaultTabController.of(context);
    return Container(
      height: 48,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final index = controller.index;
          return Row(
            children: [
              for (var i = 0; i < _labels.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Semantics(
                  selected: index == i,
                  button: true,
                  label: _labels[i],
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => controller.animateTo(i),
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: index == i
                            ? Colors.white.withOpacity(.14)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _labels[i],
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.2,
                          fontWeight:
                              index == i ? FontWeight.w600 : FontWeight.w500,
                          color: index == i
                              ? AppColors.textPrimary
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
