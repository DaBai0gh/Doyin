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
import '../../widgets/refractive_glass.dart';
import 'package:kyant_glass/kyant_glass.dart';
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
      bottomNavigationBar: TracesNavigationBar(
        index: _index,
        unread: unread,
        onTap: _onTap,
        backdrop: _glassBackdrop,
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
    this.backdrop,
  });

  final int index;
  final int unread;
  final ValueChanged<int> onTap;

  /// 折射用的背景源；拿不到就退回普通模糊
  final KyantBackdrop? backdrop;

  @override
  State<TracesNavigationBar> createState() => _TracesNavigationBarState();
}

class _TracesNavigationBarState extends State<TracesNavigationBar> {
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
    final highContrast = MediaQuery.of(context).highContrast;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return Padding(
      padding:
          EdgeInsets.fromLTRB(12, 0, 12, NavigationMetrics.safeBottom(context)),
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
                        child: RefractiveGlass(
                          radius: height / 2,
                          tint: const Color(0x26FFFFFF),
                          blur: 3,
                          refractionHeight: 16,
                          refractionAmount: 14,
                          dispersion: .45,
                          highlight: .55,
                          backdrop: widget.backdrop,
                          child: SizedBox(
                            height: height,
                            child: Stack(
                              children: [
                                // 极淡暗纱：亮画面上白字也能读（HIG 的动态对比）
                                const Positioned.fill(
                                  child: ColoredBox(color: Color(0x22000000)),
                                ),
                                // 选中态：第二块玻璃，正好套住当前 tab
                                AnimatedPositioned(
                                  duration: reduceMotion
                                      ? Duration.zero
                                      : const Duration(milliseconds: 140),
                                  curve: Curves.easeOutCubic,
                                  left: activeSlot * slotWidth + 4,
                                  width: slotWidth - 8,
                                  top: 4,
                                  bottom: 4,
                                  // 选中态：叠一层更亮的玻璃，正好套住整格
                                  child: const _Indicator(),
                                ),
                                Row(
                                  children: [
                                    for (var i = 0; i < 4; i++)
                                      Expanded(
                                        child: Semantics(
                                          label: _labels[i],
                                          button: true,
                                          selected: activeSlot == i,
                                          child: _Pressable(
                                            onTap: () =>
                                                widget.onTap(_slots[i]),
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
                                                                ? FontWeight
                                                                    .w700
                                                                : FontWeight
                                                                    .w500,
                                                        color: highContrast &&
                                                                activeSlot == i
                                                            ? Colors.black
                                                            : Colors.white,
                                                        shadows: const [
                                                          Shadow(
                                                              blurRadius: 6,
                                                              color: Color(
                                                                  0x8A000000)),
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
                                                              shape: BoxShape
                                                                  .circle,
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
                    child: RefractiveGlass(
                      radius: height / 2,
                      tint: const Color(0x4D000000),
                      blur: 3,
                      refractionHeight: 14,
                      refractionAmount: 16,
                      backdrop: widget.backdrop,
                      child: SizedBox(
                        height: height,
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
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 选中态玻璃：尺寸由外层约束决定，正好等于一个 tab 格子
class _Indicator extends StatelessWidget {
  const _Indicator();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x47FFFFFF), Color(0x1FFFFFFF)],
        ),
        border: Border.all(color: const Color(0x59FFFFFF), width: .9),
        boxShadow: const [
          BoxShadow(color: Color(0x1FFFFFFF), blurRadius: 10),
        ],
      ),
    );
  }
}

/// 抖音式按压：按下 0.92 + 轻震动，松手回弹，没有水波纹。
class _Pressable extends StatefulWidget {
  const _Pressable({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down == v) return;
    setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.of(context).disableAnimations;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        HapticFeedback.selectionClick();
        _set(true);
      },
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _down && !reduce ? .93 : 1,
        duration: Duration(milliseconds: _down ? 70 : 180),
        curve: _down ? Curves.easeOut : Curves.easeOutBack,
        child: widget.child,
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
