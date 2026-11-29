import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/tokens.dart';
import '../../data/api/device_bridge.dart';
import '../../data/api/web_engine.dart';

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

    // 1) 引擎
    _add('引擎就绪', WebEngine.instance.isReady ? '✅ 是' : '❌ 否');

    // 2) cookie
    final raw = await DeviceBridge.cookie('https://www.douyin.com');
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

    // 3) 测试请求：热榜
    try {
      final hot = await WebEngine.instance.get('/aweme/v1/web/hot/search/list/',
          {'detail_list': 1}).timeout(const Duration(seconds: 15));
      final n = ((hot['data'] as Map?)?['word_list'] as List?)?.length ?? 0;
      _add('热榜请求', n > 0 ? '✅ $n 条' : '⚠️ 返回空（可能是签名/风控）');
    } catch (e) {
      _add('热榜请求', '❌ $e');
    }

    // 4) 测试请求：feed
    try {
      final f = await WebEngine.instance.get('/aweme/v1/web/tab/feed/', {
        'count': 6,
        'refresh_index': 1,
        'tag_id': '',
        'refer_id': '',
        'gps_access': 0,
        'address_book_access': 0,
      }).timeout(const Duration(seconds: 20));
      final list = (f['aweme_list'] as List?) ?? const [];
      _add('推荐流请求', list.isNotEmpty ? '✅ ${list.length} 条' : '⚠️ 空列表');
      if (list.isNotEmpty) {
        final first = (list.first as Map);
        final video = (first['video'] as Map?) ?? {};
        final urls =
            ((video['play_addr'] as Map?)?['url_list'] as List?) ?? const [];
        _add('播放地址', urls.isEmpty ? '❌ 没有' : '✅ ${urls.length} 个');
      }
    } catch (e) {
      _add('推荐流请求', '❌ $e');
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
            icon: const Icon(Icons.refresh, size: 20),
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
              icon: const Icon(Icons.copy, size: 16),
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
