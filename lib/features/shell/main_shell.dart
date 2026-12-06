import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../state/auth_state.dart';
import '../../state/message_controller.dart';
import '../../widgets/login_gate.dart';
import '../../widgets/login_pages.dart';
import '../../widgets/traces_loader.dart';
import '../../widgets/refractive_glass.dart';
import 'package:kyant_glass/kyant_glass.dart';
import '../friends/friends_page.dart';
import '../feed/feed_page.dart';
import '../messages/messages_page.dart';
import '../profile/me_page.dart';
import '../publish/publish_page.dart';
import 'traces_nav_bar.dart';
import 'web_engine_host.dart';

/// 主框架：底部五宫格（首页/朋友/发布/消息/我）
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  /// 全 App 共用的玻璃背景：评论面板、预览卡都折射这一层
  final KyantBackdropController _glassBackdrop = KyantBackdropController();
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
          // 背景层：供浮在上面的面板做真实折射
          GlassBackdropHost(
            controller: _glassBackdrop,
            child: Stack(
              children: [
                IndexedStack(
                  index: _index,
                  children: [
                    TickerMode(
                        enabled: _index == 0, child: FeedPage(key: _feedKey)),
                    TickerMode(
                        enabled: _index == 1,
                        child: const _Gated(
                          child: FriendsPage(),
                          customGate: FriendsLoginPage(),
                          title: '登录后看朋友',
                          hint: '朋友动态需要先登录抖音',
                        )),
                    const SizedBox.shrink(), // 占位：发布是抬起的按钮
                    TickerMode(
                        enabled: _index == 3,
                        child: const _Gated(
                          child: MessagesPage(),
                          customGate: MessagesLoginPage(),
                          title: '登录后看消息',
                          hint: '私信和互动通知需要先登录抖音',
                        )),
                    TickerMode(
                        enabled: _index == 4,
                        child: const _Gated(
                          child: MePage(),
                          title: '登录后查看',
                          hint: '',
                          customGate: MeLoginPage(),
                        )),
                  ],
                ),
                // ⚠️ 隐藏 WebView：所有 cookie 由它生成，不能删
                const WebEngineHost(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: TracesNavBar(
        index: _index,
        unread: unread,
        onTap: _onTap,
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
      return const ColoredBox(
        color: Color(0xFF000000),
        child: Center(child: TracesLoader(size: 110)),
      );
    }
    if (!auth.loggedIn) {
      return customGate ?? LoginGate(title: title, hint: hint);
    }
    return child;
  }
}
