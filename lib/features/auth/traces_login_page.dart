import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/api/device_bridge.dart';
import '../../widgets/app_icon.dart';
import 'douyin_login_page.dart';

/// 未登录时展示的登录页。
///
/// 背景是白色（用户明确要求），排版按抖音的登录页来：
/// 大标题 + 一句说明 + 主按钮 + 其他登录方式 + 协议。
///
/// 三种方式都接真实链路：
/// - 手机号登录：走抖音官方网页登录页（可输手机号/验证码），这是目前唯一
///   能真正拿到 session 的路径；
/// - 网页登录：同一套 WebView，只是入口文案不同；
/// - 抖音 App 登录：拉起抖音客户端的授权深链，装了就跳，没装就给提示。
class TracesLoginPage extends StatelessWidget {
  const TracesLoginPage({super.key, this.reason});

  /// 为什么被带到这里，例如「登录后看消息」
  final String? reason;

  Future<void> _webLogin(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DouyinLoginPage()),
    );
    if (context.mounted) Navigator.of(context).maybePop();
  }

  Future<void> _appLogin(BuildContext context) async {
    final ok = await DeviceBridge.openUrl('snssdk1128://');
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('没找到抖音 App，用手机号或网页登录吧')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const AppIcon(AppIcons.close,
                        size: 22, color: Color(0xFF111114)),
                    tooltip: '关闭',
                  ),
                  const Spacer(),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                '登录 Traces',
                style: TextStyle(
                  fontSize: 28,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF111114),
                  letterSpacing: -.4,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                reason ?? '登录后同步你的作品、收藏、消息和关注',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Color(0xFF5A5A63),
                ),
              ),
              const SizedBox(height: 32),
              _PrimaryButton(
                label: '手机号登录',
                onTap: () => _webLogin(context),
              ),
              const SizedBox(height: 12),
              _GhostButton(
                label: '用抖音网页登录',
                icon: AppIcons.qr_code_2,
                onTap: () => _webLogin(context),
              ),
              const SizedBox(height: 12),
              _GhostButton(
                label: '打开抖音 App 授权',
                icon: AppIcons.open_in_new,
                onTap: () => _appLogin(context),
              ),
              const Spacer(),
              const Text(
                '登录即表示同意《用户协议》和《隐私政策》。\nTraces 是第三方客户端，登录凭据只保存在本机。',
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

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.douyinRed,
          foregroundColor: Colors.white,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }
}

class _GhostButton extends StatelessWidget {
  const _GhostButton({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: AppIcon(icon, size: 20, color: const Color(0xFF111114)),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: const Color(0xFF111114),
          backgroundColor: const Color(0xFFF4F4F6),
          side: BorderSide.none,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
