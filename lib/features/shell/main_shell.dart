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
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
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
  const TracesNavigationBar({
    super.key,
    required this.index,
    required this.unread,
    required this.onTap,
  });

  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  @override
  State<TracesNavigationBar> createState() => _TracesNavigationBarState();
}

class _TracesNavigationBarState extends State<TracesNavigationBar> {
  /// Apple 液态玻璃：厚一点、折射强一点，边缘才有可读的折射带。
  static const _glassSettings = LiquidGlassSettings(
    thickness: 22,
    blur: 12,
    refractiveIndex: 1.42,
    chromaticAberration: .012,
    lightIntensity: .55,
    saturation: 1.4,
  );

  /// 发布按钮是品牌红玻璃，透光率低一些，白加号才够清楚。
  static const _publishGlassSettings = LiquidGlassSettings(
    thickness: 26,
    blur: 10,
    refractiveIndex: 1.5,
    glassColor: Color(0x8CFE2C55),
    lightIntensity: .7,
    saturation: 1.6,
  );

  static const _slots = [0, 1, 3, 4];
  static const _labels = ['首页', '朋友', '消息', '我'];

  int? _preview;

  void _dragTo(double x, double width) {
    if (width <= 0) return;
    final ratio = (x / width).clamp(0.0, 1.0);
    final slot = (ratio * 4).floor().clamp(0, 3);
    if (_preview == _slots[slot]) return;
    HapticFeedback.selectionClick();
    setState(() => _preview = _slots[slot]);
  }

  void _endDrag() {
    final next = _preview;
    setState(() => _preview = null);
    if (next != null) widget.onTap(next);
  }

  @override
  Widget build(BuildContext context) {
    final activeSlot = _slots.indexOf(_preview ?? widget.index);
    final height = NavigationMetrics.barHeight(context);
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final highContrast = MediaQuery.of(context).highContrast;
    const gutter = 12.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          gutter, 0, gutter, NavigationMetrics.safeBottom(context)),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SizedBox(
            height: height,
            child: Row(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final slotWidth = box.maxWidth / 4;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onLongPressStart: (d) =>
                            _dragTo(d.localPosition.dx, box.maxWidth),
                        onLongPressMoveUpdate: (d) =>
                            _dragTo(d.localPosition.dx, box.maxWidth),
                        onLongPressCancel: () =>
                            setState(() => _preview = null),
                        onLongPressEnd: (_) => _endDrag(),
                        child: LiquidGlass.withOwnLayer(
                          glassContainsChild: true,
                          settings: _glassSettings,
                          shape: LiquidRoundedSuperellipse(
                              borderRadius: height / 2),
                          child: Stack(
                            children: [
                              AnimatedPositioned(
                                duration: reduceMotion
                                    ? Duration.zero
                                    : Duration(
                                        milliseconds:
                                            _preview == null ? 260 : 90),
                                curve: _preview == null
                                    ? Curves.easeOutBack
                                    : Curves.easeOut,
                                left: activeSlot * slotWidth,
                                width: slotWidth,
                                top: 0,
                                bottom: 0,
                                child: _Indicator(
                                  width: slotWidth - 14,
                                  height: height - 14,
                                  stretch: _preview == null ? 0 : .8,
                                ),
                              ),
                              Row(
                                children: [
                                  for (var i = 0; i < 4; i++)
                                    Expanded(
                                      child: Semantics(
                                        label: _labels[i],
                                        button: true,
                                        selected: activeSlot == i,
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
                                                  Text(
                                                    _labels[i],
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      letterSpacing: .2,
                                                      fontWeight:
                                                          activeSlot == i
                                                              ? FontWeight.w700
                                                              : FontWeight.w500,
                                                      color: highContrast &&
                                                              activeSlot == i
                                                          ? Colors.black
                                                          : Colors.white,
                                                      shadows: highContrast
                                                          ? null
                                                          : const [
                                                              Shadow(
                                                                blurRadius: 6,
                                                                color: Color(
                                                                    0x66000000),
                                                              )
                                                            ],
                                                    ),
                                                  ),
                                                  if (i == 2 &&
                                                      widget.unread > 0)
                                                    Positioned(
                                                      top: -4,
                                                      right: -9,
                                                      child: Semantics(
                                                        label:
                                                            '${widget.unread}条未读消息',
                                                        child: Container(
                                                          width: 7,
                                                          height: 7,
                                                          decoration:
                                                              const BoxDecoration(
                                                            color: AppColors
                                                                .douyinRed,
                                                            shape:
                                                                BoxShape.circle,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  label: '发布作品',
                  button: true,
                  child: SizedBox(
                    width: height,
                    height: height,
                    child: LiquidGlass.withOwnLayer(
                      glassContainsChild: true,
                      settings: _publishGlassSettings,
                      shape: LiquidRoundedSuperellipse(
                          borderRadius: height / 2),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => widget.onTap(2),
                        child: const Center(
                          child: AppIcon(AppIcons.add_rounded, size: 20),
                        ),
                      ),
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

/// 选中态的玻璃指示器：轻微拉长 / 压扁，内部再叠一层高光。
class _Indicator extends StatelessWidget {
  const _Indicator({
    required this.width,
    required this.height,
    required this.stretch,
  });

  final double width;
  final double height;
  final double stretch;

  @override
  Widget build(BuildContext context) {
    final w = width * (1 + .12 * stretch);
    return Center(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        width: w,
        height: height * (1 - .05 * stretch),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(height),
          color: Colors.white.withOpacity(.16),
          border: Border.all(color: Colors.white.withOpacity(.34), width: .8),
          boxShadow: [
            BoxShadow(
              color: Colors.white.withOpacity(.10 + .10 * stretch),
              blurRadius: 10 + 8 * stretch,
            ),
          ],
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
