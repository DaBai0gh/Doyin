import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/api/douyin_api.dart';
import '../../data/models/live.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/avatar.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/traces_loader.dart';
import 'live_room_page.dart';

/// 直播广场：两列卡片，下拉刷新 + 触底加载更多。
///
/// 接口是 `/webcast/feed/`，一次给一批；翻页靠「要更多条」再合并去重，
/// 因为 Web 端的这个接口没有稳定的 cursor。
class LivePage extends StatefulWidget {
  const LivePage({super.key});

  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage> {
  final List<LiveRoom> _rooms = [];
  final Set<String> _seen = {};
  final ScrollController _scroll = ScrollController();

  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  int _want = 20;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) _loadMore();
    });
    _refresh();
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  DouyinApi get _api => context.read<DouyinApi>();

  Future<void> _refresh() async {
    setState(() {
      _loading = _rooms.isEmpty;
      _error = null;
      _want = 20;
    });
    try {
      final rooms = await _api.liveFeed(count: _want);
      if (!mounted) return;
      setState(() {
        _rooms.clear();
        _seen.clear();
        for (final r in rooms) {
          if (r.id.isEmpty || !_seen.add(r.id)) continue;
          _rooms.add(r);
        }
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _friendly(e);
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _loading || _rooms.isEmpty) return;
    setState(() => _loadingMore = true);
    _want += 20;
    try {
      final rooms = await _api.liveFeed(count: _want);
      if (!mounted) return;
      setState(() {
        for (final r in rooms) {
          if (r.id.isEmpty || !_seen.add(r.id)) continue;
          _rooms.add(r);
        }
      });
    } catch (_) {
      // 加载更多失败不打断已有内容，也不弹错
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  /// 把 Dio 的异常翻成人话；不确定的原因就说不确定
  String _friendly(Object e) {
    final text = '$e';
    if (text.contains('429')) return '请求太频繁了，等十几秒再刷新。';
    if (text.contains('403')) return '抖音拒绝了这次请求，可能是 cookie 过期，回首页刷一下再进来。';
    if (text.contains('404')) return '直播接口地址变了，需要更新版本。';
    if (text.contains('timeout') || text.contains('超时')) {
      return '网络超时，检查一下网络再重试。';
    }
    if (text.contains('SocketException') || text.contains('网络')) {
      return '连不上抖音，检查网络或代理。';
    }
    return '直播列表没加载出来，稍后重试。';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('直播')),
      body: _loading
          ? const Center(child: TracesLoader(size: 36))
          : _rooms.isEmpty
              ? _Empty(error: _error, onRetry: _refresh)
              : RefreshIndicator(
                  onRefresh: _refresh,
                  child: GridView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: .74,
                    ),
                    // 末尾多一格放「加载更多」
                    itemCount: _rooms.length + (_loadingMore ? 1 : 0),
                    itemBuilder: (context, i) {
                      if (i >= _rooms.length) {
                        return const Center(child: TracesLoader(size: 28));
                      }
                      return _RoomCard(room: _rooms[i]);
                    },
                  ),
                ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  const _RoomCard({required this.room});

  final LiveRoom room;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label:
          '${room.nickname} 的直播${room.title.isEmpty ? '' : '：${room.title}'}',
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => LiveRoomPage(room: room)),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              CoverImage(url: room.cover),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xE6000000)],
                    stops: [.45, 1],
                  ),
                ),
              ),
              // 直播中角标
              Positioned(
                left: 8,
                top: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.douyinRed,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    '直播中',
                    style: TextStyle(
                        fontSize: 10, fontWeight: FontWeight.w700, height: 1.2),
                  ),
                ),
              ),
              // 观看人数
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(.45),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AppIcon(AppIcons.remove_red_eye,
                          size: 11, color: Colors.white70),
                      const SizedBox(width: 3),
                      Text(
                        Fmt.count(room.online),
                        style: const TextStyle(
                            fontSize: 10.5, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 8,
                right: 8,
                bottom: 8,
                child: Row(
                  children: [
                    Avatar(url: room.avatar, size: 26),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            room.title.isEmpty ? room.nickname : room.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              height: 1.25,
                            ),
                          ),
                          if (room.title.isNotEmpty)
                            Text(
                              room.nickname,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                                height: 1.3,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.error, required this.onRetry});

  final String? error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppIcon(AppIcons.live_tv_outlined,
                size: 40, color: Colors.white24),
            const SizedBox(height: 12),
            Text(
              error ?? '现在没有正在播的直播',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13, color: AppColors.textTertiary, height: 1.5),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('重试')),
          ],
        ),
      ),
    );
  }
}
