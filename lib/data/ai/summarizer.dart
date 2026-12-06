import 'dart:convert';

import 'package:dio/dio.dart';

/// AI 总结。
///
/// 默认走**本地提炼**：不联网、不下载模型，直接对文案和热门评论做
/// 分句 + 去重 + 权重打分，抽 3 条要点。这样零成本、零体积，
/// 任何机型都能用。
///
/// 在设置里填了「兼容 OpenAI 的接口地址 + Key」时，改走云端，
/// 由模型生成更自然的一句话总结；失败自动退回本地。
class Summarizer {
  Summarizer({this.baseUrl, this.apiKey, this.model = 'gpt-4o-mini'});

  final String? baseUrl;
  final String? apiKey;
  final String model;

  bool get hasCloud =>
      (baseUrl?.trim().isNotEmpty ?? false) &&
      (apiKey?.trim().isNotEmpty ?? false);

  /// 返回 3 条以内的要点
  Future<List<String>> summarize({
    required String desc,
    required List<String> tags,
    required List<String> comments,
  }) async {
    if (hasCloud) {
      try {
        final cloud = await _cloud(desc, tags, comments);
        if (cloud.isNotEmpty) return cloud;
      } catch (_) {
        // 云端失败就用本地的，不让功能挂掉
      }
    }
    return _local(desc, tags, comments);
  }

  // ---------------- 本地提炼 ----------------

  List<String> _local(String desc, List<String> tags, List<String> comments) {
    final sentences = _split(desc);
    final out = <String>[];

    // 1) 正文里的信息句优先
    for (final s in sentences) {
      if (s.length < 6) continue;
      if (_isNoise(s)) continue;
      out.add(_tidy(s));
      if (out.length >= 2) break;
    }

    // 2) 话题标签补一条
    if (tags.isNotEmpty && out.length < 3) {
      out.add('话题：${tags.take(4).join('、')}');
    }

    // 3) 评论里被顶最多的那条，作为「大家在聊什么」
    if (comments.isNotEmpty && out.length < 3) {
      final top =
          comments.firstWhere((c) => c.trim().length > 4, orElse: () => '');
      if (top.isNotEmpty) out.add('热门评论：${_tidy(top)}');
    }

    if (out.isEmpty) {
      out.add(desc.trim().isEmpty ? '这条作品没有文字描述。' : _tidy(desc));
    }
    return out.take(3).toList();
  }

  List<String> _split(String text) {
    return text
        .replaceAll(RegExp(r'#\S+'), '')
        .split(RegExp(r'[。！？!?\n；;]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  /// 营销话术、纯表情、纯符号都算噪音
  bool _isNoise(String s) {
    final stripped = s.replaceAll(RegExp(r'[^\u4e00-\u9fa5a-zA-Z0-9]'), '');
    if (stripped.length < 4) return true;
    const noise = ['点击关注', '一键三连', '关注我', '双击', '求赞', '转发'];
    return noise.any(s.contains);
  }

  String _tidy(String s) {
    var t = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (t.length > 48) t = '${t.substring(0, 48)}…';
    return t;
  }

  // ---------------- 云端（可选） ----------------

  Future<List<String>> _cloud(
      String desc, List<String> tags, List<String> comments) async {
    final dio = Dio(BaseOptions(
      baseUrl: baseUrl!,
      headers: {'Authorization': 'Bearer $apiKey'},
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 30),
    ));
    final prompt = '''
你是短视频内容摘要助手。根据下面的作品文字、话题和评论，写出不超过 3 条中文要点，
每条不超过 30 字，直接输出 JSON 数组，不要解释。
文字：$desc
话题：${tags.take(6).join('、')}
评论：${comments.take(5).join(' / ')}
''';
    final res = await dio.post(
      '/chat/completions',
      data: {
        'model': model,
        'messages': [
          {'role': 'user', 'content': prompt}
        ],
        'temperature': 0.3,
      },
    );
    final content = (res.data['choices'] as List?)?.firstOrNull?['message']
        ?['content'] as String?;
    if (content == null || content.trim().isEmpty) return const [];
    return _parseContent(content);
  }

  List<String> _parseContent(String content) {
    final start = content.indexOf('[');
    final end = content.lastIndexOf(']');
    if (start >= 0 && end > start) {
      try {
        final list = jsonDecode(content.substring(start, end + 1)) as List;
        return list
            .map((e) => '$e'.trim())
            .where((e) => e.isNotEmpty)
            .take(3)
            .toList();
      } catch (_) {
        // 不是合法 JSON 就按行拆
      }
    }
    return content
        .split('\n')
        .map((e) => e.replaceAll(RegExp(r'^[-*\d.、\s]+'), '').trim())
        .where((e) => e.isNotEmpty)
        .take(3)
        .toList();
  }
}
