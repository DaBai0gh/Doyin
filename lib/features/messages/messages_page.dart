import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/message.dart';
import '../../state/message_controller.dart';
import '../../widgets/avatar.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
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
      final c = context.read<MessageController>();
      if (c.conversations.isEmpty) c.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<MessageController>();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('消息'),
          bottom: const TabBar(
            isScrollable: false,
            labelPadding: EdgeInsets.zero,
            labelColor: AppColors.textPrimary,
            unselectedLabelColor: AppColors.textTertiary,
            indicatorColor: Colors.white,
            dividerColor: Colors.transparent,
            labelStyle: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            unselectedLabelStyle: TextStyle(fontSize: 16),
            tabs: [
              Tab(height: 42, text: '私信'),
              Tab(height: 42, text: '互动通知'),
              Tab(height: 42, text: '新关注'),
            ],
          ),
        ),
        body: c.loading && c.conversations.isEmpty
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
            : TabBarView(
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

class _ConversationList extends StatelessWidget {
  const _ConversationList({required this.controller});

  final MessageController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.conversations.isEmpty) {
      return const EmptyState(icon: Icons.chat_bubble_outline, text: '还没有私信');
    }
    return ListView.separated(
      itemCount: controller.conversations.length,
      separatorBuilder: (_, __) => const Divider(height: 0.5, indent: 74),
      itemBuilder: (context, i) {
        final conv = controller.conversations[i];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: Stack(
            clipBehavior: Clip.none,
            children: [
              Avatar(url: conv.peer.avatar, size: 48),
              if (conv.unread > 0)
                Positioned(
                  right: -4,
                  top: -2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.douyinRed,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${conv.unread}',
                      style: const TextStyle(fontSize: 10, color: Colors.white),
                    ),
                  ),
                ),
            ],
          ),
          title: Text(
            conv.peer.nickname,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
          subtitle: Text(
            conv.lastText,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textTertiary,
            ),
          ),
          trailing: Text(
            Fmt.timeAgo(conv.updateTime),
            style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
          ),
          onTap: () {
            controller.markConversationRead(conv.sessionId);
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ChatPage(conversation: conv)),
            );
          },
        );
      },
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
      return const EmptyState(icon: Icons.notifications_none, text: '还没有互动通知');
    }
    return ListView.builder(
      itemCount: items.length,
      itemBuilder: (context, i) {
        final n = items[i];
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 4,
          ),
          leading: Avatar(url: n.user.avatar, size: 44),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  n.user.nickname,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14.5),
                ),
              ),
              const SizedBox(width: 6),
              Icon(_iconOf(n.type), size: 13, color: AppColors.douyinRed),
            ],
          ),
          subtitle: Text(
            n.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.textTertiary,
            ),
          ),
          trailing: n.cover == null
              ? Text(
                  Fmt.timeAgo(n.time),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textTertiary,
                  ),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: SizedBox(
                    width: 42,
                    height: 56,
                    child: CoverImage(url: n.cover!),
                  ),
                ),
        );
      },
    );
  }

  IconData _iconOf(NoticeType t) => switch (t) {
        NoticeType.like => Icons.favorite,
        NoticeType.comment => Icons.mode_comment,
        NoticeType.at => Icons.alternate_email,
        NoticeType.follow => Icons.person_add,
        NoticeType.system => Icons.campaign_outlined,
      };
}

class _FollowList extends StatelessWidget {
  const _FollowList({required this.controller});

  final MessageController controller;

  @override
  Widget build(BuildContext context) {
    final follows =
        controller.notices.where((n) => n.type == NoticeType.follow).toList();
    if (follows.isEmpty) {
      return const EmptyState(icon: Icons.person_add_alt, text: '还没有新的关注');
    }
    return ListView.separated(
      itemCount: follows.length,
      separatorBuilder: (_, __) => const Divider(height: 0.5, indent: 74),
      itemBuilder: (context, i) {
        final f = follows[i];
        return ListTile(
          leading: Avatar(url: f.user.avatar, size: 46),
          title: Text(f.user.nickname, style: const TextStyle(fontSize: 15)),
          subtitle: Text(
            Fmt.timeAgo(f.time),
            style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.douyinRed,
              borderRadius: BorderRadius.circular(999),
            ),
            child: const Text(
              '回关',
              style: TextStyle(fontSize: 12.5, color: Colors.white),
            ),
          ),
        );
      },
    );
  }
}
