import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../app.dart';
import '../../core/constants.dart';
import '../../core/env.dart';
import '../../core/theme/app_colors.dart';
import '../auth/douyin_login_page.dart';
import 'diagnostics_page.dart';
import '../../data/local/local_store.dart';
import '../../state/ui_style.dart';
import '../../state/video_pool.dart';
import '../../widgets/app_icon.dart' show AppIcon;

/// 设置：播放、缓存、数据源、关于
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int _historyCount = 0;
  int _draftCount = 0;
  final TextEditingController _aiBase = TextEditingController();
  final TextEditingController _aiKey = TextEditingController();
  bool _aiLoaded = false;

  @override
  void initState() {
    super.initState();
    _refreshCounts();
    _loadAi();
  }

  @override
  void dispose() {
    _aiBase.dispose();
    _aiKey.dispose();
    super.dispose();
  }

  /// AI 配置只在第一次打开时读一次，避免每次重建覆盖用户正在输入的内容
  Future<void> _loadAi() async {
    if (_aiLoaded) return;
    _aiLoaded = true;
    final base = await LocalStore.instance.getText('ai_base_url');
    final key = await LocalStore.instance.getText('ai_api_key');
    if (!mounted) return;
    setState(() {
      _aiBase.text = base ?? '';
      _aiKey.text = key ?? '';
    });
  }

  Future<void> _saveAi() async {
    await LocalStore.instance.setText('ai_base_url', _aiBase.text.trim());
    await LocalStore.instance.setText('ai_api_key', _aiKey.text.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content:
            Text(_aiBase.text.trim().isEmpty ? '已保存：只用本地提炼' : '已保存：优先用云端总结'),
      ),
    );
  }

  /// 清 cookie：LocalStore 里那份缓存是启动时读的那份，
  /// 内存里还有一份要等重启才换，所以这里把话说清楚。
  Future<void> _clearCookie() async {
    await LocalStore.instance.setText('cookie_cache', '');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已清除本地 cookie 缓存，重启 App 后生效')),
    );
  }

  Future<void> _refreshCounts() async {
    final h = await LocalStore.instance.history();
    final d = await LocalStore.instance.drafts();
    if (!mounted) return;
    setState(() {
      _historyCount = h.length;
      _draftCount = d.length;
    });
  }

  String get _modeLabel => switch (Env.mode) {
        RunMode.webview => '内置引擎（不需要外部软件）',
        RunMode.bridge => '本地桥接（bridge）',
        RunMode.live => '直连签名服务（live）',
      };

  String get _endpoint => switch (Env.mode) {
        RunMode.webview => '全部请求在 App 内的页面里发出',
        RunMode.bridge => Env.bridgeBaseUrl,
        RunMode.live => Env.signBaseUrl,
      };

  @override
  Widget build(BuildContext context) {
    final play = context.watch<PlaySettings>();

    return Scaffold(
      appBar: AppBar(title: const Text('设置')),
      body: ListView(
        children: [
          _Section('播放'),
          SwitchListTile(
            value: play.autoPlay,
            onChanged: play.setAutoPlay,
            title: const Text('进入即播放', style: TextStyle(fontSize: 14)),
            subtitle: const Text('关掉后需要点一下才播',
                style:
                    TextStyle(fontSize: 11.5, color: AppColors.textTertiary)),
          ),
          SwitchListTile(
            value: play.muted,
            onChanged: play.setMuted,
            title: const Text('默认静音', style: TextStyle(fontSize: 14)),
            subtitle: const Text('进视频先静音，点音量再开',
                style:
                    TextStyle(fontSize: 11.5, color: AppColors.textTertiary)),
          ),
          SwitchListTile(
            value: play.wifiOnly,
            onChanged: play.setWifiOnly,
            title: const Text('仅 Wi-Fi 下预加载', style: TextStyle(fontSize: 14)),
            subtitle: const Text('省流量：移动网只加载当前页',
                style:
                    TextStyle(fontSize: 11.5, color: AppColors.textTertiary)),
          ),
          _Section('本地数据'),
          ListTile(
            leading: const AppIcon(AppIcons.history, size: 20),
            title: const Text('观看历史', style: TextStyle(fontSize: 14)),
            subtitle: Text('$_historyCount 条',
                style: const TextStyle(
                    fontSize: 11.5, color: AppColors.textTertiary)),
            trailing: TextButton(
              onPressed: _historyCount == 0
                  ? null
                  : () async {
                      await LocalStore.instance.clearHistory();
                      _refreshCounts();
                    },
              child: const Text('清空'),
            ),
          ),
          ListTile(
            leading: const AppIcon(AppIcons.edit_note, size: 20),
            title: const Text('草稿箱', style: TextStyle(fontSize: 14)),
            subtitle: Text('$_draftCount 条',
                style: const TextStyle(
                    fontSize: 11.5, color: AppColors.textTertiary)),
            trailing: TextButton(
              onPressed: _draftCount == 0
                  ? null
                  : () async {
                      await LocalStore.instance.clearDrafts();
                      _refreshCounts();
                    },
              child: const Text('清空'),
            ),
          ),
          _Section('账号'),
          ListTile(
            leading: const AppIcon(AppIcons.login_rounded, size: 20),
            title: const Text('登录抖音', style: TextStyle(fontSize: 14)),
            subtitle: const Text('App 内打开网页版，扫码或手机号，登录后把 cookie 同步给桥',
                style:
                    TextStyle(fontSize: 11.5, color: AppColors.textTertiary)),
            trailing: const AppIcon(AppIcons.chevron_right,
                color: AppColors.textTertiary),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const DouyinLoginPage(),
              ),
            ),
          ),
          _Section('数据源'),
          ListTile(
            leading: const AppIcon(AppIcons.cable, size: 20),
            title: const Text('当前模式', style: TextStyle(fontSize: 14)),
            subtitle: Text('$_modeLabel · $_endpoint',
                style: const TextStyle(
                    fontSize: 11.5, color: AppColors.textTertiary)),
            trailing: TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: _endpoint));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('地址已复制')),
                );
              },
              child: const Text('复制'),
            ),
          ),
          ListTile(
            leading: const AppIcon(AppIcons.dns_outlined, size: 20),
            title: const Text('切到真实数据'),
            subtitle: const Text(
              '改 lib/core/env.dart 的 mode 为 bridge，并让 tools/douyin-bridge 跑起来',
              style: TextStyle(fontSize: 11.5, color: AppColors.textTertiary),
            ),
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('见 tools/douyin-bridge/README.md')),
            ),
          ),
          _Section('外观'),
          _ThemePicker(controller: context.watch<ThemeController>()),
          _StylePicker(controller: context.watch<UiStyleController>()),
          _Section('AI 总结'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              children: [
                TextField(
                  controller: _aiBase,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    hintText: '接口地址，例如 https://api.openai.com/v1',
                    prefixIcon: AppIcon(AppIcons.link, size: 18),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _aiKey,
                  obscureText: true,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    hintText: 'API Key（留空就只用本地提炼）',
                    prefixIcon: AppIcon(AppIcons.lock_outline, size: 18),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        '填了就优先走云端模型，失败自动回本地提炼。不填完全不联网。',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ),
                    FilledButton(onPressed: _saveAi, child: const Text('保存')),
                  ],
                ),
              ],
            ),
          ),
          _Section('登录状态'),
          ListTile(
            leading: const AppIcon(AppIcons.logout, size: 20),
            title: const Text('清除登录 Cookie', style: TextStyle(fontSize: 14)),
            subtitle:
                const Text('清掉本地缓存，重启后重新登录', style: TextStyle(fontSize: 11.5)),
            trailing: TextButton(
              onPressed: _clearCookie,
              child: const Text('清除'),
            ),
          ),
          _Section('排查'),
          ListTile(
            leading: const AppIcon(AppIcons.monitor_heart_outlined, size: 20),
            title: const Text('连接诊断', style: TextStyle(fontSize: 14)),
            subtitle: const Text('刷不出视频时点这里，看是引擎、cookie 还是接口的问题',
                style:
                    TextStyle(fontSize: 11.5, color: AppColors.textTertiary)),
            trailing: const AppIcon(AppIcons.chevron_right,
                color: AppColors.textTertiary),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DiagnosticsPage()),
            ),
          ),
          _Section('关于'),
          ListTile(
            leading: const AppIcon(AppIcons.info_outline, size: 20),
            title: const Text('版本', style: TextStyle(fontSize: 14)),
            subtitle: const Text('${Const.appName} v1.2 · 第三方客户端',
                style:
                    TextStyle(fontSize: 11.5, color: AppColors.textTertiary)),
          ),
          ListTile(
            leading: const AppIcon(AppIcons.code, size: 20),
            title: const Text('源码'),
            subtitle: const Text('github.com/DaBai0gh/Doyin',
                style:
                    TextStyle(fontSize: 11.5, color: AppColors.textTertiary)),
            trailing: const AppIcon(AppIcons.copy, size: 16),
            onTap: () {
              Clipboard.setData(
                const ClipboardData(text: 'https://github.com/DaBai0gh/Doyin'),
              );
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('链接已复制')),
              );
            },
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 6),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}

/// 主题三选一：跟随系统 / 浅色 / 深色
class _ThemePicker extends StatelessWidget {
  const _ThemePicker({required this.controller});

  final ThemeController controller;

  @override
  Widget build(BuildContext context) {
    const options = <(ThemeMode, String)>[
      (ThemeMode.system, '跟随系统'),
      (ThemeMode.light, '浅色'),
      (ThemeMode.dark, '深色'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Row(
        children: [
          for (final (mode, label) in options)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _Choice(
                  label: label,
                  selected: controller.mode == mode,
                  onTap: () => controller.setMode(mode),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context);
    final dark = scheme.brightness == Brightness.dark;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? (dark ? const Color(0x2EFFFFFF) : const Color(0xFFE6E6EA))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: selected
                  ? (dark ? const Color(0x59FFFFFF) : const Color(0xFF111114))
                  : (dark ? const Color(0x1FFFFFFF) : const Color(0xFFE6E6EA)),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: dark ? Colors.white : const Color(0xFF111114),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 界面风格：液态玻璃 / 原版抖音。即时生效并落盘。
class _StylePicker extends StatelessWidget {
  const _StylePicker({required this.controller});

  final UiStyleController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _StyleOption(
                label: '液态玻璃',
                selected: controller.glass,
                onTap: () => controller.setGlass(true),
              ),
              const SizedBox(width: 10),
              _StyleOption(
                label: '原版抖音',
                selected: !controller.glass,
                onTap: () => controller.setGlass(false),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            controller.glass
                ? '底栏、发布按钮和弹层用折射玻璃，背景会透上来'
                : '底栏和弹层用纯色，跟抖音原版一致，省电也更快',
            style:
                const TextStyle(fontSize: 11.5, color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _StyleOption extends StatelessWidget {
  const _StyleOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primary.withOpacity(.16)
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? AppColors.primary : Colors.transparent,
                width: 1.2,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
