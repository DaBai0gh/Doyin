import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/ai/summarizer.dart';
import '../../data/api/douyin_api.dart';
import '../../data/local/local_store.dart';
import '../../data/models/video.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/traces_loader.dart';

/// 作品总结底部弹层。
///
/// 文案和热门评论一起交给 [Summarizer]：本机有云端配置就走云端，
/// 没配置就走本地提炼，都不需要联网也能出结果。
Future<void> showAiSummary(
  BuildContext context,
  VideoItem video, {
  String? sourceLabel,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _AiSummarySheet(video: video, sourceLabel: sourceLabel),
  );
}

class _AiSummarySheet extends StatefulWidget {
  const _AiSummarySheet({required this.video, this.sourceLabel});
  final VideoItem video;

  /// 底部那行小字，默认是「依据文案与前 10 条评论提炼」
  final String? sourceLabel;

  @override
  State<_AiSummarySheet> createState() => _AiSummarySheetState();
}

class _AiSummarySheetState extends State<_AiSummarySheet> {
  List<String>? _points;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _run();
  }

  Future<void> _run() async {
    final api = context.read<DouyinApi>();
    final store = LocalStore.instance;
    final baseUrl = await store.getText('ai_base_url');
    final apiKey = await store.getText('ai_api_key');

    // 评论只是补充信息，拿不到也照常总结文案
    var comments = <String>[];
    try {
      final page = await api.comments(widget.video.id);
      comments = page.items.take(10).map((c) => c.text).toList();
    } catch (_) {
      comments = const [];
    }

    try {
      final points = await Summarizer(
        baseUrl: baseUrl,
        apiKey: apiKey,
      ).summarize(
        desc: widget.video.desc,
        tags: widget.video.tags,
        comments: comments,
      );
      if (!mounted) return;
      setState(() => _points = points);
    } catch (_) {
      if (!mounted) return;
      setState(() => _failed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Color(0xFF141416),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  AppIcon(AppIcons.info_outline, size: 18),
                  SizedBox(width: 8),
                  Text(
                    'AI 总结',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (_failed)
                const Text(
                  '没总结出来，稍后再试',
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.5,
                    color: Color(0xFFB9B9C0),
                  ),
                )
              else if (_points == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(child: TracesLoader(size: 36)),
                )
              else
                for (final p in _points!)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 7, right: 10),
                          child: SizedBox(
                            width: 4,
                            height: 4,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Color(0xFF9B9BA3),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            p,
                            style: const TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: Color(0xFFEDEDF0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              const SizedBox(height: 6),
              Text(
                _points == null && !_failed
                    ? '正在读文案和评论'
                    : (widget.sourceLabel ?? '依据文案与前 10 条评论提炼'),
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8A8A93),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
