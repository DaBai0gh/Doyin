import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../data/api/cookie_provider.dart';
import '../../data/api/device_bridge.dart';
import '../../state/auth_state.dart';
import '../../widgets/app_icon.dart';
import 'douyin_login_page.dart';

/// 登录入口。
///
/// 三条路都是真的，各自的边界写在按钮下面，不假装能做到：
/// 1. 手机号 / 扫码：走抖音官方网页登录（唯一能真正拿到会话的路径）；
/// 2. 抖音 App 授权：拉起抖音客户端，让它在自己的登录态里完成授权。
///    抖音没有公开给第三方的 OAuth 回调，App 回来时不会带授权码，
///    所以这里只能等 App 把用户登录后，再从网页侧读回会话；
///    拿不到就明说，不伪造登录成功。
class TracesLoginPage extends StatefulWidget {
  const TracesLoginPage({super.key, this.reason});

  final String? reason;

  @override
  State<TracesLoginPage> createState() => _TracesLoginPageState();
}

class _TracesLoginPageState extends State<TracesLoginPage>
    with WidgetsBindingObserver {
  bool _waitingApp = false;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    _poll?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waitingApp) {
      _readSessionAfterApp();
    }
  }

  Future<void> _webLogin() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DouyinLoginPage()),
    );
    if (mounted && context.read<AuthState>().loggedIn) {
      Navigator.of(context).maybePop(true);
    }
  }

  /// 拉起抖音 App。它返回后不会带授权码，所以只能回来看会话有没有变。
  Future<void> _appLogin() async {
    final ok = await DeviceBridge.openUrl('snssdk1128://');
    if (!mounted) return;
    if (!ok) {
      _toast('这台设备没有可用的抖音 App，用手机号或网页登录');
      return;
    }
    HapticFeedback.selectionClick();
    setState(() => _waitingApp = true);
    _toast('在抖音里登录后返回这里，会自动检查登录状态');
    // 用户可能一直不回来，30 秒后停止等待，避免一直转圈
    _poll?.cancel();
    _poll = Timer(const Duration(seconds: 30), () {
      if (mounted) setState(() => _waitingApp = false);
    });
  }

  Future<void> _readSessionAfterApp() async {
    _poll?.cancel();
    await CookieProvider.instance.refreshFromWebView();
    if (!mounted) return;
    final auth = context.read<AuthState>();
    await auth.refresh();
    if (!mounted) return;
    setState(() => _waitingApp = false);
    if (auth.loggedIn) {
      Navigator.of(context).maybePop(true);
    } else {
      _toast('抖音 App 的登录态不会自动同步给第三方，请用网页登录一次');
    }
  }

  void _toast(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: '返回',
                  padding: EdgeInsets.zero,
                  constraints:
                      const BoxConstraints.tightFor(width: 40, height: 40),
                  icon: const AppIcon(AppIcons.arrow_back_ios_new,
                      size: 20, color: Color(0xFF111114)),
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                '登录 Traces',
                style: TextStyle(
                  fontSize: 30,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.6,
                  color: Color(0xFF111114),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.reason ?? '登录后同步你的作品、收藏、消息和关注',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Color(0xFF5A5A63),
                ),
              ),
              const SizedBox(height: 30),
              _Primary(
                label: '手机号 / 扫码登录',
                onTap: _webLogin,
              ),
              const SizedBox(height: 8),
              const Text(
                '在抖音官方登录页完成，成功后自动回到这里',
                style: TextStyle(fontSize: 12, color: Color(0xFF8A8A93)),
              ),
              const SizedBox(height: 20),
              _Secondary(
                label: _waitingApp ? '正在等抖音返回…' : '打开抖音 App',
                icon: AppIcons.open_in_new,
                busy: _waitingApp,
                onTap: _waitingApp ? null : _appLogin,
              ),
              const SizedBox(height: 8),
              const Text(
                '抖音未向第三方开放授权登录，App 里的登录不会自动同步；'
                '这里只负责把你送过去，回来会用网页会话核对一次',
                style: TextStyle(
                    fontSize: 12, height: 1.5, color: Color(0xFF8A8A93)),
              ),
              const Spacer(),
              const Text(
                'Traces 是第三方客户端，登录由抖音网页处理',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.6,
                  color: Color(0xFF8A8A93),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Primary extends StatelessWidget {
  const _Primary({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.douyinRed,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999)),
            textStyle:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          child: Text(label),
        ),
      );
}

class _Secondary extends StatelessWidget {
  const _Secondary({
    required this.label,
    required this.icon,
    required this.onTap,
    this.busy = false,
  });

  final String label;
  final String icon;
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: busy
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : AppIcon(icon, size: 20, color: const Color(0xFF111114)),
          label: Text(label),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF111114),
            backgroundColor: const Color(0xFFF4F4F6),
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999)),
            textStyle:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ),
      );
}
