import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../state/auth_state.dart';
import '../../state/message_controller.dart';
import '../../widgets/login_gate.dart';
import '../../widgets/login_pages.dart';
import '../../widgets/traces_loader.dart';
import '../../widgets/app_icon.dart';
import '../../core/theme/navigation_metrics.dart';
import '../friends/friends_page.dart';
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
              TickerMode(enabled: _index == 0, child: FeedPage(key: _feedKey)),
              TickerMode(
                  enabled: _index == 1,
                  child: const _Gated(
                    child: FriendsPage(),
                    customGate: FriendsLoginPage(),
                    title: '登录后看朋友',
                    hint: '朋友动态需要先登录抖音',
                  )),
              SizedBox.shrink(), // 占位：发布是抬起的按钮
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
      bottomNavigationBar: TracesNavigationBar(
        index: _index,
        unread: unread,
        onTap: _onTap,
      ),
    );
  }
}

class TracesNavigationBar extends StatefulWidget {
  const TracesNavigationBar(
      {required this.index, required this.unread, required this.onTap});
  final int index;
  final int unread;
  final ValueChanged<int> onTap;
  @override
  State<TracesNavigationBar> createState() => _TracesNavigationBarState();
}

class _TracesNavigationBarState extends State<TracesNavigationBar> {
  static const _slots = [0, 1, 3, 4];
  static const _labels = ['首页', '朋友', '消息', '我'];
  int? _preview;

  void _dragTo(double x, double width) {
    final slot = (x / (width / 4)).floor().clamp(0, 3);
    if (_preview == _slots[slot]) return;
    HapticFeedback.selectionClick();
    setState(() => _preview = _slots[slot]);
  }

  @override
  Widget build(BuildContext context) {
    final active = _slots.indexOf(_preview ?? widget.index);
    final height = NavigationMetrics.barHeight(context);
    final reduced = MediaQuery.of(context).disableAnimations;
    final contrast = MediaQuery.of(context).highContrast;
    return Padding(
      padding:
          EdgeInsets.fromLTRB(12, 0, 12, NavigationMetrics.safeBottom(context)),
      child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Row(children: [
              Expanded(
                  child: LayoutBuilder(
                      builder: (context, box) => GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onLongPressStart: (d) =>
                                _dragTo(d.localPosition.dx, box.maxWidth),
                            onLongPressMoveUpdate: (d) =>
                                _dragTo(d.localPosition.dx, box.maxWidth),
                            onLongPressCancel: () =>
                                setState(() => _preview = null),
                            onLongPressEnd: (_) {
                              final next = _preview;
                              setState(() => _preview = null);
                              if (next != null) widget.onTap(next);
                            },
                            child: _Glass(
                                height: height,
                                child: Stack(children: [
                                  AnimatedPositioned(
                                    duration: reduced
                                        ? Duration.zero
                                        : const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    left: active * box.maxWidth / 4 + 5,
                                    top: 5,
                                    bottom: 5,
                                    width: box.maxWidth / 4 - 10,
                                    child: DecoratedBox(
                                        decoration: BoxDecoration(
                                            color: contrast
                                                ? Colors.white
                                                : Colors.white.withOpacity(
                                                    _preview != null
                                                        ? 0.16
                                                        : 0.10),
                                            borderRadius: BorderRadius.circular(
                                                height / 2),
                                            border: Border.all(
                                                color: Colors.white
                                                    .withOpacity(0.25),
                                                width: 0.6))),
                                  ),
                                  Row(children: [
                                    for (var i = 0; i < 4; i++)
                                      Expanded(
                                          child: Semantics(
                                        label: _labels[i],
                                        button: true,
                                        selected: active == i,
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(height / 2),
                                          onTap: () => widget.onTap(_slots[i]),
                                          child: SizedBox(
                                              height: height,
                                              child: Center(
                                                  child: Stack(
                                                      clipBehavior: Clip.none,
                                                      children: [
                                                    Text(_labels[i],
                                                        style: TextStyle(
                                                            fontSize: 14,
                                                            fontWeight:
                                                                active == i
                                                                    ? FontWeight
                                                                        .w700
                                                                    : FontWeight
                                                                        .w500,
                                                            color: contrast &&
                                                                    active == i
                                                                ? Colors.black
                                                                : Colors
                                                                    .white)),
                                                    if (i == 2 &&
                                                        widget.unread > 0)
                                                      Positioned(
                                                          top: -5,
                                                          right: -10,
                                                          child: Semantics(
                                                              label:
                                                                  '${widget.unread}条未读消息',
                                                              child: Container(
                                                                  width: 7,
                                                                  height: 7,
                                                                  decoration: const BoxDecoration(
                                                                      color: AppColors
                                                                          .douyinRed,
                                                                      shape: BoxShape
                                                                          .circle)))),
                                                  ]))),
                                        ),
                                      )),
                                  ]),
                                ])),
                          ))),
              const SizedBox(width: 10),
              Semantics(
                label: '发布作品',
                button: true,
                child: _Glass(
                    height: height,
                    width: height,
                    child: InkWell(
                        borderRadius: BorderRadius.circular(height / 2),
                        onTap: () => widget.onTap(2),
                        child: SizedBox.expand(
                            child: Center(
                                child: const AppIcon(AppIcons.add_rounded,
                                    size: 26))))),
              ),
            ]),
          )),
    );
  }
}

/// Flutter 对系统玻璃材质的近似，仅用于浮动功能层。
class _Glass extends StatelessWidget {
  const _Glass({required this.child, required this.height, this.width});
  final Widget child;
  final double height;
  final double? width;
  @override
  Widget build(BuildContext context) {
    final contrast = MediaQuery.of(context).highContrast;
    final radius = BorderRadius.circular(height / 2);
    final surface = DecoratedBox(
      decoration: BoxDecoration(
          color: contrast ? const Color(0xFF202024) : const Color(0x66202024),
          borderRadius: radius,
          gradient: contrast
              ? null
              : const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xCC202024), Color(0xBB17171B)]),
          border: Border.all(
              color: contrast ? Colors.white : const Color(0x55FFFFFF),
              width: contrast ? 1.2 : 0.7)),
      child: Material(type: MaterialType.transparency, child: child),
    );
    return SizedBox(
        width: width,
        height: height,
        child: ClipRRect(
            borderRadius: radius,
            child: contrast
                ? surface
                : BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: surface)));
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
