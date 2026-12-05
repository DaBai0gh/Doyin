import '../../widgets/app_icon.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/api/douyin_api.dart';
import '../../data/models/video.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/empty_state.dart';
import '../search/video_detail_page.dart';

/// 我的收藏：九宫格封面，点进沉浸播放
class CollectionPage extends StatefulWidget {
  const CollectionPage({super.key});

  @override
  State<CollectionPage> createState() => _CollectionPageState();
}

class _CollectionPageState extends State<CollectionPage> {
  final List<VideoItem> _items = [];
  bool _loading = true;
  bool _more = true;
  String? _cursor;
  String? _error;
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400)
        _load(more: true);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    if (!more) setState(() => _loading = true);
    try {
      final page = await context
          .read<DouyinApi>()
          .collectVideos(cursor: more ? _cursor : null);
      if (!mounted) return;
      setState(() {
        if (!more) _items.clear();
        final seen = _items.map((e) => e.id).toSet();
        _items.addAll(page.items.where((e) => !seen.contains(e.id)));
        _cursor = page.cursor;
        _more = page.hasMore;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _more = false;
        _error = '$e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('我的收藏')),
      body: _loading && _items.isEmpty
          ? const Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white38),
              ),
            )
          : _items.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      EmptyState(
                        icon: AppIcons.star_border,
                        text: _error != null ? '加载失败' : '还没有收藏的视频',
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                          onPressed: () => _load(), child: const Text('重试')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: () => _load(),
                  child: GridView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(1.5),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 1.5,
                      crossAxisSpacing: 1.5,
                      childAspectRatio: 0.75,
                    ),
                    itemCount: _items.length + (_more ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i >= _items.length) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(14),
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white24),
                            ),
                          ),
                        );
                      }
                      final v = _items[i];
                      return GestureDetector(
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => VideoDetailPage(
                                videos: _items, initialIndex: i),
                          ),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CoverImage(url: v.cover),
                            Positioned(
                              left: 5,
                              bottom: 5,
                              child: Row(
                                children: [
                                  const AppIcon(AppIcons.play_arrow_rounded,
                                      size: 13, color: Colors.white),
                                  const SizedBox(width: 2),
                                  Text(
                                    v.playCount > 0 ? '${v.playCount}' : '',
                                    style: const TextStyle(
                                        fontSize: 10.5, color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }
}
