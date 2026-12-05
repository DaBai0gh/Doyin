import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../state/auth_state.dart';
import '../../state/message_controller.dart';
import '../../widgets/login_gate.dart';
import '../../widgets/login_pages.dart';
import '../feed/feed_page.dart';
import '../messages/messages_page.dart';
import '../profile/me_page.dart';
import '../publish/publish_page.dart';
import 'web_engine_host.dart';

/// 主框架：底部五宫格（首页/朋友/发布/消息/我）
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;
  final GlobalKey<FeedPageState> _feedKey = GlobalKey<FeedPageState>();
  DateTime _lastTap = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MessageController>().load();
    });
  }

  void _onTap(int i) {
    HapticFeedback.selectionClick();
    // 双击「首页」刷新（抖音/快手都有的手势）
    if (i == 0) {
      final now = DateTime.now();
      if (now.difference(_lastTap) < const Duration(milliseconds: 320)) {
        _feedKey.currentState?.refreshCurrent();
        _lastTap = DateTime.fromMillisecondsSinceEpoch(0);
        return;
      }
      _lastTap = now;
    }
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
      body: Stack(
        children: [
          IndexedStack(
            index: _index,
            children: [
              FeedPage(key: _feedKey),
              const _Gated(
                child: FeedPage(showTabs: false, initialTab: 0),
                title: '登录后看朋友',
                hint: '朋友动态需要先登录抖音',
              ),
              SizedBox.shrink(), // 占位：发布是抬起的按钮
              const _Gated(
                child: MessagesPage(),
                title: '登录后看消息',
                hint: '私信和互动通知需要先登录抖音',
              ),
              const _Gated(
                child: MePage(),
                title: '登录后查看',
                hint: '',
                customGate: MeLoginPage(),
              ),
            ],
          ),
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
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(14, 0, 14, 12),
      child: Row(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(27),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
                child: Container(
                  height: 54,
                  decoration: BoxDecoration(
                    // 顶部亮、底部暗，模拟玻璃高光
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.white.withOpacity(0.20),
                        Colors.white.withOpacity(0.09),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(27),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.26),
                      width: 0.9,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.22),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      _NavItem(
                          label: '首页',
                          selected: index == 0,
                          onTap: () => onTap(0)),
                      _NavItem(
                          label: '朋友',
                          selected: index == 1,
                          onTap: () => onTap(1)),
                      _NavItem(
                          label: '消息',
                          selected: index == 3,
                          badge: unread,
                          onTap: () => onTap(3)),
                      _NavItem(
                          label: '我',
                          selected: index == 4,
                          onTap: () => onTap(4)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          GestureDetector(onTap: () => onTap(2), child: _PublishButton()),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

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
        child: Center(
          // 选中块宽度固定，四个 tab 视觉对齐
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            width: selected ? 64 : 56,
            height: 38,
            decoration: BoxDecoration(
              color: selected
                  ? Colors.white.withOpacity(0.92)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(19),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.16),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 200),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected
                        ? const Color(0xFF0B0B0F)
                        : Colors.white.withOpacity(0.68),
                  ),
                  child: Text(label),
                ),
                if (badge > 0)
                  Positioned(
                    right: 4,
                    top: -5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: AppColors.douyinRed,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                      constraints: const BoxConstraints(minWidth: 15),
                      child: Text(
                        badge > 99 ? '99+' : '$badge',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 8, color: Colors.white, height: 1.4),
                      ),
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

class _Gated extends StatelessWidget {
  const _Gated({
    required this.child,
    required this.title,
    required this.hint,
    this.customGate,
  });

  final Widget child;
  final String title;
  final String hint;
  final Widget? customGate;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    if (!auth.ready) {
      return const Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child:
              CircularProgressIndicator(strokeWidth: 2, color: Colors.white24),
        ),
      );
    }
    if (!auth.loggedIn) {
      return customGate ?? LoginGate(title: title, hint: hint);
    }
    return child;
  }
}

/// 抖音原版加号：白底圆角方块，背后红青两层错位
class _PublishButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 52,
      height: 36,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 3,
            child: Container(
              width: 46,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.douyinCyan,
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
          Positioned(
            left: 6,
            top: 3,
            child: Container(
              width: 46,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.douyinRed,
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
          Positioned(
            left: 3,
            top: 1,
            child: Container(
              width: 46,
              height: 30,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(9),
              ),
              child:
                  const Icon(Icons.add_rounded, color: Colors.black, size: 22),
            ),
          ),
        ],
      ),
    );
  }
}
