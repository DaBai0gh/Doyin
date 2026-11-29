import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../state/message_controller.dart';
import '../feed/feed_page.dart';
import '../messages/messages_page.dart';
import '../profile/me_page.dart';
import '../publish/publish_page.dart';

/// 主框架：底部五宫格（首页/朋友/发布/消息/我）
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MessageController>().load();
    });
  }

  void _onTap(int i) {
    if (i == 2) {
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => const PublishPage()));
      return;
    }
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<MessageController>().unreadTotal;

    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _index,
        children: const [
          FeedPage(),
          FeedPage(showTabs: false, initialTab: 0),
          SizedBox.shrink(), // 占位：发布是抬起的按钮
          MessagesPage(),
          MePage(),
        ],
      ),
      bottomNavigationBar: _BottomBar(
        index: _index,
        unread: unread,
        onTap: _onTap,
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.index,
    required this.unread,
    required this.onTap,
  });

  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final overVideo = index == 0 || index == 1;
    return Container(
      color: overVideo ? null : AppColors.bg,
      decoration: overVideo
          ? const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Color(0xE6000000)],
              ),
            )
          : null,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 52,
          child: Row(
            children: [
              _NavItem(
                  icon: Icons.home,
                  label: '首页',
                  selected: index == 0,
                  onTap: () => onTap(0)),
              _NavItem(
                  icon: Icons.group,
                  label: '朋友',
                  selected: index == 1,
                  onTap: () => onTap(1)),
              Expanded(
                child: GestureDetector(
                  onTap: () => onTap(2),
                  child: Center(child: _PublishButton()),
                ),
              ),
              _NavItem(
                  icon: Icons.message,
                  label: '消息',
                  selected: index == 3,
                  badge: unread,
                  onTap: () => onTap(3)),
              _NavItem(
                  icon: Icons.person,
                  label: '我',
                  selected: index == 4,
                  onTap: () => onTap(4)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 24,
                  color: selected ? AppColors.primary : AppColors.textTertiary,
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color:
                        selected ? AppColors.primary : AppColors.textTertiary,
                  ),
                ),
              ],
            ),
            if (badge > 0)
              Positioned(
                top: 6,
                right: 22,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.douyinRed,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge > 99 ? '99+' : '$badge',
                    style: const TextStyle(fontSize: 9, color: Colors.white),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// 发布键：白底 + 红青错位，抖音经典的五宫格中间那个
class _PublishButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 45,
      height: 30,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 1,
            child: Container(
              width: 40,
              height: 27,
              decoration: BoxDecoration(
                color: AppColors.douyinCyan,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          Positioned(
            left: 5,
            top: 2,
            child: Container(
              width: 40,
              height: 27,
              decoration: BoxDecoration(
                color: AppColors.douyinRed,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          Positioned(
            left: 2.5,
            top: 1.5,
            child: Container(
              width: 40,
              height: 27,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.add, color: Colors.black, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}
