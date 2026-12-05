import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/constants.dart';
import '../../core/theme/tokens.dart';
import '../../data/api/device_bridge.dart';
import 'engine_preview_page.dart';
import '../../data/api/cookie_provider.dart';
import '../../data/api/dio_douyin_api.dart';

/// 诊断：卡住的时候看这里，能直接看出是哪一环断了
class DiagnosticsPage extends StatefulWidget {
  const DiagnosticsPage({super.key});

  @override
  State<DiagnosticsPage> createState() => _DiagnosticsPageState();
}

class _DiagnosticsPageState extends State<DiagnosticsPage> {
  final List<MapEntry<String, String>> _rows = [];
  bool _running = true;

  @override
  void initState() {
    super.initState();
    _run();
  }

  void _add(String k, String v) {
    if (!mounted) return;
    setState(() => _rows.add(MapEntry(k, v)));
  }

  Future<void> _run() async {
    setState(() {
      _rows.clear();
      _running = true;
    });

    // 0) 先把 cookie 同步到位，否则后面读到的都是空
    final syncOk = await CookieProvider.instance.ensureReady();
    _add('同步 Cookie', syncOk ? '✅ 已拿到 ttwid' : '❌ 失败');

    // 1) 引擎
    _add('Cookie 就绪', CookieProvider.instance.isReady ? '✅ 是' : '❌ 否');
    _add(
        '页面标题',
        CookieProvider.instance.pageTitle.isEmpty
            ? '（未加载）'
            : CookieProvider.instance.pageTitle);
    _add(
        '页面地址',
        CookieProvider.instance.pageUrl.isEmpty
            ? '（未加载）'
            : CookieProvider.instance.pageUrl);

    // 2) cookie（详细）
    final raw = await DeviceBridge.cookie('https://www.douyin.com');
    final hasTtwid = raw.contains('ttwid=');
    final hasAcSig = raw.contains('__ac_signature=');
    final hasMs = raw.contains('msToken=') || raw.contains('msToken=');
    _add('ttwid', hasTtwid ? '✅ 有' : '❌ 缺（页面 JS 没跑完）');
    _add('__ac_signature', hasAcSig ? '✅ 有' : '⚠️ 缺');
    _add('msToken', hasMs ? '✅ 有' : '⚠️ 缺（正常，请求时由服务端生成）');
    if (raw.isNotEmpty) {
      _add('Cookie 头', raw.length > 120 ? '${raw.substring(0, 120)}…' : raw);
    }
    final keys = raw
        .split(';')
        .map((e) => e.trim())
        .where((e) => e.contains('='))
        .map((e) => e.substring(0, e.indexOf('=')))
        .where((e) => e.isNotEmpty)
        .toList();
    _add('Cookie 数量', '${keys.length}');
    _add(
        '关键 Cookie',
        keys
            .where((k) => [
                  'ttwid',
                  'sessionid',
                  'sid_tt',
                  'msToken',
                  '__ac_signature'
                ].contains(k))
            .join(', ')
            .ifEmpty('（无）'));

    // 2.5) WebView 环境
    final wv = await DeviceBridge.webviewInfo();
    _add('WebView 包', '${wv['webviewPackage'] ?? '?'}');
    _add('WebView 版本', '${wv['webviewVersion'] ?? '?'}');
    _add('接受 Cookie', '${wv['acceptCookie'] ?? '?'}');

    // 3) 测试请求：热榜
    try {
      final hot =
          await DioDouyinApi().hotBoard().timeout(const Duration(seconds: 20));
      _add('热榜请求', hot.isNotEmpty ? '✅ ${hot.length} 条' : '⚠️ 返回空（签名/风控）');
    } catch (e) {
      _add('热榜请求', '❌ $e');
    }

    // 4) 测试请求：推荐流
    try {
      final page = await DioDouyinApi()
          .feed(type: FeedType.recommend, count: 10)
          .timeout(const Duration(seconds: 25));
      _add(
          '推荐流', page.items.isNotEmpty ? '✅ ${page.items.length} 条' : '⚠️ 空列表');
      if (page.items.isNotEmpty) {
        final v = page.items.first;
        _add('播放地址', v.playUrl.isEmpty ? '❌ 没有' : '✅ 有');
        _add('封面', v.cover.isEmpty ? '❌ 没有' : '✅ 有');
        _add(
            '作者', v.author.nickname.isEmpty ? '❌ 空' : '✅ ${v.author.nickname}');
        _add('点赞数', '${v.diggCount}');
      }
    } catch (e) {
      _add('推荐流', '❌ $e');
    }

    setState(() => _running = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('连接诊断'),
        actions: [
          IconButton(
            icon: const AppIcon(AppIcons.refresh, size: 20),
            onPressed: _running ? null : _run,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(T.x4),
        children: [
          Container(
            padding: const EdgeInsets.all(T.x3),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(T.r10),
            ),
            child: const Text(
              '这里会真的发一次请求，结果直接说明卡在哪：引擎没起来、cookie 缺、还是接口返回空。',
              style: TextStyle(
                  fontSize: 12, height: 1.5, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: T.x4),
          if (_running)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white24),
                ),
              ),
            ),
          ..._rows.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: T.x3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 96,
                      child: Text(e.key,
                          style: const TextStyle(
                              fontSize: 12.5, color: AppColors.textTertiary)),
                    ),
                    Expanded(
                      child: SelectableText(e.value,
                          style: const TextStyle(fontSize: 12.5, height: 1.4)),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: T.x4),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const EnginePreviewPage()),
            ),
            icon: const AppIcon(AppIcons.open_in_new, size: 16),
            label: const Text('打开引擎页面（看它到底加载了什么）'),
          ),
          if (_rows.isNotEmpty) ...[
            const SizedBox(height: T.x4),
            OutlinedButton.icon(
              onPressed: () {
                final text =
                    _rows.map((e) => '${e.key}: ${e.value}').join('\n');
                Clipboard.setData(ClipboardData(text: text));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('已复制，可直接发给我')),
                );
              },
              icon: const AppIcon(AppIcons.copy, size: 16),
              label: const Text('复制诊断结果'),
            ),
          ],
        ],
      ),
    );
  }
}

extension _IfEmpty on String {
  String ifEmpty(String fallback) => isEmpty ? fallback : this;
}
