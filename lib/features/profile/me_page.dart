import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/env.dart';
import '../../core/theme/app_colors.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/user.dart';
import '../../state/auth_state.dart';
import '../auth/douyin_login_page.dart';
import 'user_profile_page.dart';

/// 我的：没登录就显示登录引导，不显示任何假账号。
class MePage extends StatelessWidget {
  const MePage({super.key});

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
    if (!auth.loggedIn) return const _LoginPrompt();

    return FutureBuilder<User>(
      future: context.read<DouyinApi>().me(),
      builder: (context, snap) {
        if (snap.hasError) return _ErrorView(error: '${snap.error}');
        if (!snap.hasData) {
          return const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Colors.white38),
            ),
          );
        }
        return UserProfilePage(uid: snap.data!.uid, showBack: false);
      },
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 86,
              height: 86,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.06),
                border: Border.all(color: Colors.white.withOpacity(0.12)),
              ),
              child: const Icon(Icons.person_outline,
                  size: 40, color: Colors.white38),
            ),
            const SizedBox(height: 22),
            const Text('未登录',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text(
              '登录后才能看关注、发作品、收消息',
              style: TextStyle(fontSize: 13, color: AppColors.textTertiary),
            ),
            const SizedBox(height: 26),
            SizedBox(
              width: 220,
              height: 46,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.douyinRed,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24)),
                ),
                onPressed: () async {
                  final ok = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(
                      builder: (_) =>
                          const DouyinLoginPage(bridgeUrl: Env.bridgeBaseUrl),
                    ),
                  );
                  if (ok == true && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('已登录')),
                    );
                  }
                },
                child: const Text('登录抖音',
                    style:
                        TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(height: 14),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const DouyinLoginPage(bridgeUrl: Env.bridgeBaseUrl),
                ),
              ),
              child: const Text('用网页扫码登录',
                  style:
                      TextStyle(fontSize: 12.5, color: AppColors.textTertiary)),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error});
  final String error;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 40, color: Colors.white30),
            const SizedBox(height: 12),
            const Text('连不上桥接服务', style: TextStyle(fontSize: 15)),
            const SizedBox(height: 6),
            Text(
              '${Env.bridgeBaseUrl}\n$error',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 11.5, color: AppColors.textTertiary),
            ),
          ],
        ),
      ),
    );
  }
}
