import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/api/douyin_api.dart';
import '../../data/models/user.dart';
import 'user_profile_page.dart';

/// 我的：先取当前登录用户，再复用主页 UI
class MePage extends StatelessWidget {
  const MePage({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<User>(
      future: context.read<DouyinApi>().me(),
      builder: (context, snap) {
        if (!snap.hasData) {
          return const Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white38,
              ),
            ),
          );
        }
        return UserProfilePage(uid: snap.data!.uid, showBack: false);
      },
    );
  }
}
