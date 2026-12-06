import 'app_icon.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/tokens.dart';
import '../features/auth/douyin_login_page.dart';
import '../state/auth_state.dart';
import 'package:provider/provider.dart';

/// 未登录引导。按抖音那套：深色底 + 双色光晕 + 红色渐变按钮。
class LoginGate extends StatelessWidget {
  /// 判定逻辑统一走这里：只有「准备好了 + cookie 里确实没有 session」才显示引导。
  /// 以前只看本地布尔标记，WebView 里登录后这里还会闪一下，属于误判。
  static bool visibleFor(BuildContext context) {
    final auth = context.watch<AuthState>();
    return auth.ready && !auth.loggedIn;
  }

  const LoginGate({
    super.key,
    this.title = '登录后查看',
    this.hint = '',
    this.icon = AppIcons.lock_outline,
  });

  final String title;
  final String hint;
  final String icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.bg,
      child: Stack(
        children: [
          // 抖音标志性的红青双色光晕
          Positioned(
            top: -80,
            left: -60,
            child:
                _Glow(color: AppColors.douyinCyan.withOpacity(0.18), size: 260),
          ),
          Positioned(
            bottom: -60,
            right: -70,
            child:
                _Glow(color: AppColors.douyinRed.withOpacity(0.20), size: 280),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Colors.white.withOpacity(0.10),
                          Colors.white.withOpacity(0.04),
                        ],
                      ),
                      border: Border.all(color: Colors.white.withOpacity(0.14)),
                    ),
                    child: AppIcon(icon, size: 36, color: Colors.white54),
                  ),
                  const SizedBox(height: T.x5),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.3,
                    ),
                  ),
                  if (hint.isNotEmpty) ...[
                    const SizedBox(height: T.x2),
                    Text(
                      hint,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                  const SizedBox(height: 26),
                  // 抖音红渐变登录按钮
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const DouyinLoginPage()),
                    ),
                    child: Container(
                      width: 220,
                      height: 46,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFFF2C55), Color(0xFFFF5A7E)],
                        ),
                        borderRadius: BorderRadius.circular(23),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.douyinRed.withOpacity(0.35),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        '登录抖音',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const DouyinLoginPage()),
                    ),
                    child: const Text(
                      '扫码登录',
                      style: TextStyle(
                          fontSize: 12.5, color: AppColors.textTertiary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.color, required this.size});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withOpacity(0)],
        ),
      ),
    );
  }
}
