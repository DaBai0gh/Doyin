import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/user.dart';
import '../../state/auth_state.dart';
import '../../widgets/login_pages.dart';
import 'user_profile_page.dart';

/// 我的：没登录给引导页；登录了就拉自己的资料。
class MePage extends StatefulWidget {
  const MePage({super.key});

  @override
  State<MePage> createState() => _MePageState();
}

class _MePageState extends State<MePage> {
  User? _user;
  String? _error;
  bool _loading = false;
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.watch<AuthState>();
    if (auth.loggedIn && !_asked) {
      _asked = true;
      _load();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final u = await context
          .read<DouyinApi>()
          .me()
          .timeout(const Duration(seconds: 20));
      if (!mounted) return;
      setState(() {
        _user = u;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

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
    if (!auth.loggedIn) return const MeLoginPage();

    if (_error != null) {
      return Container(
        color: AppColors.bg,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(T.x6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.person_off_outlined,
                    size: 44, color: Colors.white24),
                const SizedBox(height: T.x3),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: AppColors.textTertiary),
                ),
                const SizedBox(height: T.x4),
                FilledButton(
                  onPressed: _load,
                  child: const Text('重新加载'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_user == null) {
      return Container(
        color: AppColors.bg,
        child: const Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
                strokeWidth: 2, color: Colors.white38),
          ),
        ),
      );
    }

    return UserProfilePage(uid: _user!.uid, showBack: false);
  }
}
