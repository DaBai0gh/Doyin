import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../data/api/device_bridge.dart';
import '../../widgets/app_icon.dart';
import 'douyin_login_page.dart';

/// 未登录时的登录页（白色）。
///
/// 结构照着抖音登录页：
/// - 左上关闭；
/// - 大标题 + 一句「为什么需要登录」；
/// - 一个主操作（手机号）+ 两个次要方式（网页 / App 授权）；
/// - 底部协议与说明。
///
/// 三种方式都是真实链路：
/// - 手机号 / 网页：进抖音官方登录页，输手机号或扫码，成功后写回本机 cookie；
/// - App 授权：拉起抖音客户端深链，装了就跳，没装给提示。
class TracesLoginPage extends StatelessWidget {
  const TracesLoginPage({super.key, this.reason});

  final String? reason;

  Future<void> _webLogin(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const DouyinLoginPage()),
    );
  }

  Future<void> _appLogin(BuildContext context) async {
    final ok = await DeviceBridge.openUrl('https://www.douyin.com/');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(ok ? '已打开抖音；请返回此处使用网页登录' : '打开失败，请使用网页登录'),
        duration: const Duration(seconds: 3),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  tooltip: '关闭',
                  icon: const AppIcon(AppIcons.close,
                      size: 22, color: Color(0xFF111114)),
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
                reason ?? '登录后同步你的作品、收藏、消息和关注',
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: Color(0xFF5A5A63),
                ),
              ),
              const SizedBox(height: 30),
              _Primary(label: '手机号登录', onTap: () => _webLogin(context)),
              const SizedBox(height: 12),
              _Secondary(
                label: '用抖音网页登录',
                icon: AppIcons.qr_code_2,
                onTap: () => _webLogin(context),
              ),
              const SizedBox(height: 12),
              _Secondary(
                label: '打开抖音',
                icon: AppIcons.open_in_new,
                onTap: () => _appLogin(context),
              ),
              const Spacer(),
              const Text(
                'Traces 是第三方客户端。登录由抖音网页处理。',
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
  });

  final String label;
  final String icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: AppIcon(icon, size: 20, color: const Color(0xFF111114)),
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
