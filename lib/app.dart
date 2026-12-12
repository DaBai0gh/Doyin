import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/env.dart';
import 'core/theme/app_theme.dart';
import 'data/api/douyin_api.dart';
import 'data/api/bridge_douyin_api.dart';
import 'data/api/http_douyin_api.dart';
import 'data/api/signer.dart';
import 'data/api/dio_douyin_api.dart';
import 'data/local/local_store.dart';
import 'features/shell/main_shell.dart';
import 'state/auth_state.dart';
import 'state/message_controller.dart';
import 'state/ui_style.dart';
import 'state/video_pool.dart';

/// 依赖装配：想换数据源只改这里
DouyinApi buildApi({String? bridgeUrl}) {
  return switch (Env.mode) {
    RunMode.webview => DioDouyinApi(),
    RunMode.bridge => BridgeDouyinApi(baseUrl: bridgeUrl ?? Env.bridgeBaseUrl),
    RunMode.live => HttpDouyinApi(
        signer: HostedSigner(
          baseUrl: Env.signBaseUrl,
          deviceId: 'douying-device',
        ),
      ),
  };
}

/// 主题模式：跟随系统 / 浅色 / 深色。
///
/// 存进 LocalStore 的 `setting_theme_mode`（LocalStore.getText 会自动加 `setting_` 前缀），
/// 值是 'system' / 'light' / 'dark'。
class ThemeController extends ChangeNotifier {
  ThemeController({ThemeMode initial = ThemeMode.dark}) : _mode = initial;

  static const _key = 'theme_mode';

  ThemeMode _mode;
  ThemeMode get mode => _mode;

  /// 启动时读回上次的选择
  static Future<ThemeMode> load() async {
    final raw = await LocalStore.instance.getText(_key);
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
  }

  /// 构造后异步读盘，读到就立刻生效（不阻塞首帧）
  Future<void> restore() async {
    final m = await load();
    if (m == _mode) return;
    _mode = m;
    notifyListeners();
  }

  Future<void> setMode(ThemeMode mode) async {
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    await LocalStore.instance.setText(
        _key,
        switch (mode) {
          ThemeMode.light => 'light',
          ThemeMode.dark => 'dark',
          ThemeMode.system => 'system',
        });
  }
}

class DouyingApp extends StatelessWidget {
  const DouyingApp({super.key, required this.api, this.themeMode});

  final DouyinApi api;

  /// 启动时读出来的主题；为空时默认深色
  final ThemeMode? themeMode;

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
        ChangeNotifierProvider<ThemeController>(
          create: (_) =>
              ThemeController(initial: themeMode ?? ThemeMode.dark)..restore(),
        ),
        ChangeNotifierProvider<UiStyleController>(
          create: (_) => UiStyleController()..restore(),
        ),
      ],
      child: const _AppView(),
    );
  }
}

class _AppView extends StatelessWidget {
  const _AppView();

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeController>();
    final glass = context.watch<UiStyleController>().glass;
    return MaterialApp(
      title: 'Traces',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: theme.mode,
      builder: (context, child) =>
          UiStyleScope(glass: glass, child: child ?? const SizedBox.shrink()),
      home: const MainShell(),
    );
  }
}
