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

class _BottomBar extends StatefulWidget {
  const _BottomBar({
    required this.index,
    required this.unread,
    required this.onTap,
  });

  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  @override
  State<_BottomBar> createState() => _BottomBarState();
}

class _BottomBarState extends State<_BottomBar> {
  /// 长按拖动时预览要切到哪个 tab（null = 没在拖）
  int? _preview;

  static const _slots = [0, 1, 3, 4]; // 对应首页/朋友/消息/我

  void _dragTo(double dx, double width) {
    final slot = (dx / (width / 4)).floor().clamp(0, 3);
    final target = _slots[slot];
    if (_preview != target) {
      HapticFeedback.selectionClick();
      setState(() => _preview = target);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _preview ?? widget.index;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) {
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  // 长按后手指横move 直接选，松手生效
                  onLongPressStart: (d) =>
                      _dragTo(d.localPosition.dx, box.maxWidth),
                  onLongPressMoveUpdate: (d) =>
                      _dragTo(d.localPosition.dx, box.maxWidth),
                  onLongPressEnd: (_) {
                    final t = _preview;
                    setState(() => _preview = null);
                    if (t != null) {
                      HapticFeedback.mediumImpact();
                      widget.onTap(t);
                    }
                  },
                  child: _Glass(
                    radius: 30,
                    height: 56,
                    child: Row(
                      children: [
                        _NavItem(
                            label: '首页',
                            selected: active == 0,
                            onTap: () => widget.onTap(0)),
                        _NavItem(
                            label: '朋友',
                            selected: active == 1,
                            onTap: () => widget.onTap(1)),
                        _NavItem(
                          label: '消息',
                          selected: active == 3,
                          badge: widget.unread,
                          onTap: () => widget.onTap(3),
                        ),
                        _NavItem(
                            label: '我',
                            selected: active == 4,
                            onTap: () => widget.onTap(4)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => widget.onTap(2),
            child: _Glass(
              radius: 18,
              height: 56,
              width: 56,
              child:
                  const Icon(Icons.add_rounded, color: Colors.white, size: 28),
            ),
          ),
        ],
      ),
    );
  }
}

/// 液态玻璃底：模糊 + 半透明白 + 内高光描边 + 外阴影
class _Glass extends StatelessWidget {
  const _Glass({
    required this.child,
    required this.radius,
    required this.height,
    this.width,
  });

  final Widget child;
  final double radius;
  final double height;
  final double? width;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
          child: Container(
            decoration: BoxDecoration(
              // 上亮下暗，做出玻璃的体积感
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withOpacity(0.22),
                  Colors.white.withOpacity(0.10),
                ],
              ),
              borderRadius: BorderRadius.circular(radius),
              border:
                  Border.all(color: Colors.white.withOpacity(0.30), width: 0.9),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.25),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Center(child: child),
          ),
        ),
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
        child: Padding(
          padding: const EdgeInsets.all(3),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(26),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.18),
                        blurRadius: 12,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Center(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 200),
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? const Color(0xFF0B0B0F)
                          : Colors.white.withOpacity(0.75),
                    ),
                    child: Text(label),
                  ),
                  if (badge > 0)
                    Positioned(
                      right: -13,
                      top: -7,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.douyinRed,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                        constraints: const BoxConstraints(minWidth: 16),
                        child: Text(
                          badge > 99 ? '99+' : '$badge',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              fontSize: 8.5, color: Colors.white, height: 1.4),
                        ),
                      ),
                    ),
                ],
              ),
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
