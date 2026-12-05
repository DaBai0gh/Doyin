import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../../data/api/cookie_provider.dart';
import '../../data/api/device_bridge.dart';
import '../../data/models/video.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/traces_loader.dart';
import '../feed/widgets/play_progress.dart';
import '../profile/user_profile_page.dart';

/// 使用接口返回的音乐地址；无独立音轨时试听当前作品声音。
class MusicPage extends StatefulWidget {
  const MusicPage({super.key, required this.video});
  final VideoItem video;
  @override
  State<MusicPage> createState() => _MusicPageState();
}

class _MusicPageState extends State<MusicPage> {
  VideoPlayerController? _audio;
  String? _error;
  bool _disposed = false;

  bool get _hasTrack => widget.video.musicUrl?.isNotEmpty ?? false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final url = _hasTrack ? widget.video.musicUrl! : widget.video.playUrl;
    if (url.isEmpty) {
      setState(() => _error = '这个作品暂时没有可试听的音轨');
      return;
    }
    final c = VideoPlayerController.networkUrl(Uri.parse(url),
        httpHeaders: const {
          'Referer': 'https://www.douyin.com/',
          'User-Agent': CookieProvider.ua
        });
    _audio = c;
    try {
      await c.initialize().timeout(const Duration(seconds: 20));
      if (_disposed) return;
      await c.setLooping(true);
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted) setState(() => _error = '音轨加载失败，请重试');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _audio?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    final c = _audio;
    return Scaffold(
      backgroundColor: const Color(0xFF08080A),
      appBar: AppBar(
          title: const Text('原声'),
          leading: IconButton(
              tooltip: '返回',
              icon: const AppIcon(AppIcons.arrow_back_ios_new),
              onPressed: () => Navigator.pop(context))),
      body: SafeArea(
          child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
              child: SizedBox(
                  width: 180,
                  height: 180,
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: CoverImage(url: v.cover)))),
          const SizedBox(height: 28),
          Text(
              v.musicTitle?.isNotEmpty == true
                  ? v.musicTitle!
                  : '原声 · ${v.author.nickname}',
              style:
                  const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
              v.musicAuthor?.isNotEmpty == true
                  ? v.musicAuthor!
                  : v.author.nickname,
              style: const TextStyle(fontSize: 15, color: Color(0xFFB9B9C0))),
          const SizedBox(height: 24),
          if (_error != null) ...[
            Text(_error!, style: const TextStyle(color: Color(0xFFB9B9C0))),
            TextButton(
                onPressed: () async {
                  final old = _audio;
                  _audio = null;
                  await old?.dispose();
                  if (!mounted) return;
                  setState(() => _error = null);
                  _load();
                },
                child: const Text('重新加载')),
          ] else if (c == null || !c.value.isInitialized)
            const Center(child: TracesLoader(size: 100))
          else
            ValueListenableBuilder<VideoPlayerValue>(
                valueListenable: c,
                builder: (_, value, __) => Column(children: [
                      FilledButton.icon(
                          onPressed: () =>
                              value.isPlaying ? c.pause() : c.play(),
                          icon: AppIcon(
                              value.isPlaying
                                  ? AppIcons.pause
                                  : AppIcons.play_arrow,
                              size: 22),
                          label: Text(value.isPlaying ? '暂停试听' : '试听原声')),
                      const SizedBox(height: 12),
                      PlayProgress(controller: c),
                      Text(_hasTrack ? '原作品音轨' : '当前作品声音，包含作品中的对白和音效',
                          style: const TextStyle(
                              fontSize: 13, color: Color(0xFFB9B9C0))),
                    ])),
          const SizedBox(height: 28),
          const Divider(),
          ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIcon(AppIcons.music_note),
              title: const Text('查看原作品'),
              subtitle:
                  Text(v.desc, maxLines: 2, overflow: TextOverflow.ellipsis),
              trailing: const AppIcon(AppIcons.open_in_new, size: 20),
              onTap: () async {
                try {
                  await DeviceBridge.openUrl(
                      'https://www.douyin.com/video/${v.id}');
                } catch (_) {
                  if (context.mounted)
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('打开失败，请稍后重试')));
                }
              }),
          ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('查看 ${v.author.nickname} 的主页'),
              trailing: const AppIcon(AppIcons.open_in_new, size: 20),
              onTap: () async {
                await c?.pause();
                if (context.mounted)
                  await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => UserProfilePage(uid: v.author.uid)));
              }),
        ]),
      )),
    );
  }
}
