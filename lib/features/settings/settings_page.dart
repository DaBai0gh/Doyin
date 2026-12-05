import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/env.dart';
import '../../core/theme/app_colors.dart';
import '../auth/douyin_login_page.dart';
import 'diagnostics_page.dart';
import '../../data/local/local_store.dart';
import '../../state/video_pool.dart';

/// 设置：播放、缓存、数据源、关于
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  int _historyCount = 0;
  int _draftCount = 0;

  @override
  void initState() {
    super.initState();
    _refreshCounts();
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
          const ListTile(
            leading: AppIcon(AppIcons.palette_outlined, size: 20),
            title: Text('主题', style: TextStyle(fontSize: 14)),
            subtitle: Text('墨影（深墨绿 + 薄荷绿 + 琥珀）',
                style:
                    TextStyle(fontSize: 11.5, color: AppColors.textTertiary)),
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
