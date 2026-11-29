import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/env.dart';
import 'core/theme/app_theme.dart';
import 'data/api/douyin_api.dart';
import 'data/api/bridge_douyin_api.dart';
import 'data/api/http_douyin_api.dart';
import 'data/api/signer.dart';
import 'data/api/webview_douyin_api.dart';
import 'features/shell/main_shell.dart';
import 'state/auth_state.dart';
import 'state/message_controller.dart';
import 'state/video_pool.dart';

/// 依赖装配：想换数据源只改这里
DouyinApi buildApi({String? bridgeUrl}) {
  return switch (Env.mode) {
    RunMode.webview => WebviewDouyinApi(),
    RunMode.bridge => BridgeDouyinApi(baseUrl: bridgeUrl ?? Env.bridgeBaseUrl),
    RunMode.live => HttpDouyinApi(
        signer: HostedSigner(
          baseUrl: Env.signBaseUrl,
          deviceId: 'douying-device',
        ),
      ),
  };
}

class DouyingApp extends StatelessWidget {
  const DouyingApp({super.key, required this.api});

  final DouyinApi api;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<DouyinApi>.value(value: api),
        ChangeNotifierProvider<PlaySettings>(
            create: (_) => PlaySettings()..load()),
        ChangeNotifierProvider<MessageController>(
          create: (_) => MessageController(api: api),
        ),
        ChangeNotifierProvider<AuthState>(create: (_) => AuthState()..load()),
      ],
      child: MaterialApp(
        title: '抖影',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark,
        home: const MainShell(),
      ),
    );
  }
}
