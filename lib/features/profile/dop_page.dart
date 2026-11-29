import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/env.dart';
import '../../core/theme/app_colors.dart';

/// 抖音开放平台（DOP）授权：拿 client_key 换用户授权，之后就能合法发布视频
class DopPage extends StatefulWidget {
  const DopPage({super.key});

  @override
  State<DopPage> createState() => _DopPageState();
}

class _DopPageState extends State<DopPage> {
  final Dio _dio = Dio(BaseOptions(baseUrl: Env.bridgeBaseUrl));
  final TextEditingController _code = TextEditingController();
  String? _authUrl;
  String? _status;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _busy = true);
    try {
      final r = await _dio.get<dynamic>('/dop/url');
      final d = r.data as Map;
      setState(() {
        _authUrl = (d['data'] as Map?)?['url']?.toString();
        _status = _authUrl == null
            ? '${d['error'] ?? '拿不到授权地址'}'
            : '未授权 → 复制链接去浏览器打开';
      });
    } catch (e) {
      setState(() => _status = '连不上桥接服务：${Env.bridgeBaseUrl}');
    } finally {
      setState(() => _busy = false);
    }
  }

  Future<void> _exchange() async {
    if (_code.text.trim().isEmpty) return;
    setState(() => _busy = true);
    try {
      final r = await _dio.get<dynamic>('/dop/exchange', queryParameters: {
        'code': _code.text.trim(),
      });
      final d = r.data as Map;
      setState(() {
        _status = d['status_code'] == 0
            ? '✅ 授权成功 open_id=${(d['data'] as Map?)?['open_id']}'
            : '❌ ${d['error']}';
      });
    } catch (e) {
      setState(() => _status = '❌ $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('开放平台授权')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            '走正规路子：在开放平台建应用拿到 client_key / client_secret，'
            '填进桥目录的 .env，然后在这里完成一次用户授权。授权后就能用'
            'open API 上传发布视频、读数据。',
            style: TextStyle(
                fontSize: 13, height: 1.6, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          _Card(
            title: '① 授权链接',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SelectableText(
                  _authUrl ?? '—',
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.textTertiary),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    FilledButton(
                      onPressed: _authUrl == null
                          ? null
                          : () {
                              Clipboard.setData(ClipboardData(text: _authUrl!));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('链接已复制，用浏览器打开')),
                              );
                            },
                      child: const Text('复制链接'),
                    ),
                    const SizedBox(width: 10),
                    TextButton(
                        onPressed: _busy ? null : _load,
                        child: const Text('刷新')),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _Card(
            title: '② 粘贴回调里的 code',
            child: Column(
              children: [
                TextField(
                  controller: _code,
                  style: const TextStyle(fontSize: 13),
                  decoration:
                      const InputDecoration(hintText: '授权后地址栏 ?code= 后面那串'),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : _exchange,
                    child: const Text('换取 access_token'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_status != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(_status!,
                  style: const TextStyle(
                      fontSize: 12.5, color: AppColors.textSecondary)),
            ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}
