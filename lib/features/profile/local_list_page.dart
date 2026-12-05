import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/local/local_store.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../search/video_detail_page.dart';

/// 本地列表：观看历史 / 草稿箱
class LocalListPage extends StatefulWidget {
  const LocalListPage({super.key, required this.drafts});

  final bool drafts;

  @override
  State<LocalListPage> createState() => _LocalListPageState();
}

class _LocalListPageState extends State<LocalListPage> {
  List<LocalEntry> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = widget.drafts
        ? await LocalStore.instance.drafts()
        : await LocalStore.instance.history();
    if (!mounted) return;
    setState(() {
      _items = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.drafts ? '草稿箱' : '观看历史'),
        actions: [
          if (_items.isNotEmpty)
            TextButton(
              onPressed: () async {
                if (widget.drafts) return;
                await LocalStore.instance.clearHistory();
                _load();
              },
              child: Text(
                widget.drafts ? '' : '清空',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white24),
              ),
            )
          : _items.isEmpty
              ? EmptyState(
                  icon: widget.drafts ? AppIcons.edit_note : AppIcons.history,
                  text: widget.drafts ? '还没有草稿' : '还没有看过视频',
                )
              : ListView.separated(
                  itemCount: _items.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 0.5, indent: 16),
                  itemBuilder: (context, i) {
                    final e = _items[i];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 6),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: SizedBox(
                          width: 56,
                          height: 76,
                          child: CoverImage(url: e.cover),
                        ),
                      ),
                      title: Text(
                        e.caption ?? (e.desc.isEmpty ? '无描述' : e.desc),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13.5),
                      ),
                      subtitle: Text(
                        widget.drafts
                            ? Fmt.timeAgo(e.time)
                            : '${e.authorName} · ${Fmt.timeAgo(e.time)}',
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.textTertiary),
                      ),
                      trailing: widget.drafts
                          ? IconButton(
                              icon: const AppIcon(AppIcons.delete_outline,
                                  size: 18),
                              onPressed: () async {
                                await LocalStore.instance.removeDraft(e.id);
                                _load();
                              },
                            )
                          : const AppIcon(AppIcons.chevron_right,
                              color: AppColors.textTertiary),
                      onTap: widget.drafts
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      VideoDetailPage(videos: [e.toVideo()]),
                                ),
                              ),
                    );
                  },
                ),
    );
  }
}
