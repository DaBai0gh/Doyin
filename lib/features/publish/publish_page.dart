import '../../widgets/app_icon.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_colors.dart';
import '../../data/api/douyin_api.dart';
import '../../data/local/local_store.dart';

/// 发布页。
class PublishPage extends StatefulWidget {
  const PublishPage({super.key});

  @override
  State<PublishPage> createState() => _PublishPageState();
}

class _PublishPageState extends State<PublishPage> {
  final TextEditingController _caption = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final List<String> _tags = [];

  XFile? _file;
  VideoPlayerController? _preview;
  bool _isPrivate = false;
  bool _publishing = false;
  String? _error;

  static const _suggestTags = ['日常', '风景', '美食', '教程', '宠物', '旅行', '健身'];

  @override
  void dispose() {
    _caption.dispose();
    _preview?.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    try {
      final f = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 15),
      );
      if (f == null) {
        return;
      }
      await _preview?.dispose();
      final c = VideoPlayerController.file(File(f.path));
      await c.initialize();
      c.setLooping(true);
      await c.play();
      if (!mounted) {
        return;
      }
      setState(() {
        _file = f;
        _preview = c;
        _error = null;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() => _error = '选择素材失败：$e');
    }
  }

  Future<void> _publish() async {
    if (_file == null) {
      setState(() => _error = '先选一段视频');
      return;
    }
    if (_caption.text.trim().isEmpty) {
      setState(() => _error = '写点什么再发吧');
      return;
    }
    setState(() {
      _publishing = true;
      _error = null;
    });
    try {
      await context.read<DouyinApi>().publish(
            localPath: _file!.path,
            caption: _caption.text.trim(),
            tags: _tags,
            isPrivate: _isPrivate,
          );
      if (!mounted) {
        return;
      }
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已提交发布')),
      );
    } catch (e) {
      if (!mounted) {
        return;
      }
      setState(() {
        _publishing = false;
        _error = '发布失败：$e';
      });
    }
  }

  Future<void> _saveDraft() async {
    await LocalStore.instance.saveDraft(caption: _caption.text, tags: _tags);
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('已存草稿')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const AppIcon(AppIcons.close, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text('发布'),
        actions: [
          TextButton(
            onPressed: _publishing ? null : _saveDraft,
            child: const Text('存草稿',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: _publishing ? null : _publish,
            child: _publishing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white38),
                  )
                : const Text('发布', style: TextStyle(color: AppColors.primary)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MediaBox(file: _file, preview: _preview, onPick: _pick),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _caption,
                  maxLines: 6,
                  maxLength: 500,
                  style: const TextStyle(fontSize: 14, height: 1.45),
                  decoration: const InputDecoration(
                    hintText: '说说这条视频的故事…',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    counterStyle:
                        TextStyle(fontSize: 10, color: AppColors.textTertiary),
                  ),
                ),
              ),
            ],
          ),
          if (_error != null) ...[
            const SizedBox(height: 4),
            Text(_error!,
                style: const TextStyle(color: AppColors.like, fontSize: 12.5)),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _suggestTags.map((t) {
              final selected = _tags.contains(t);
              return GestureDetector(
                onTap: () => setState(() {
                  if (selected) {
                    _tags.remove(t);
                  } else {
                    _tags.add(t);
                  }
                }),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary.withOpacity(0.16)
                        : AppColors.surfaceHigh,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: selected ? AppColors.primary : Colors.transparent,
                    ),
                  ),
                  child: Text(
                    '# $t',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Divider(),
          SwitchListTile(
            value: _isPrivate,
            onChanged: (v) => setState(() => _isPrivate = v),
            title: const Text('仅自己可见', style: TextStyle(fontSize: 14)),
            subtitle: const Text('开启后不出现在推荐里',
                style:
                    TextStyle(fontSize: 11.5, color: AppColors.textTertiary)),
          ),
          ListTile(
            leading: const AppIcon(AppIcons.music_note, size: 20),
            title: const Text('添加音乐', style: TextStyle(fontSize: 14)),
            trailing: const AppIcon(AppIcons.chevron_right,
                color: AppColors.textTertiary),
            onTap: () {},
          ),
          ListTile(
            leading: const AppIcon(AppIcons.location_on_outlined, size: 20),
            title: const Text('添加位置', style: TextStyle(fontSize: 14)),
            trailing: const AppIcon(AppIcons.chevron_right,
                color: AppColors.textTertiary),
            onTap: () {},
          ),
        ],
      ),
    );
  }
}

class _MediaBox extends StatelessWidget {
  const _MediaBox({
    required this.file,
    required this.preview,
    required this.onPick,
  });

  final XFile? file;
  final VideoPlayerController? preview;
  final Future<void> Function(ImageSource source) onPick;

  @override
  Widget build(BuildContext context) {
    if (file == null) {
      return Column(
        children: [
          _PickButton(
            icon: AppIcons.photo_library_outlined,
            label: '相册',
            onTap: () => onPick(ImageSource.gallery),
          ),
          const SizedBox(height: 8),
          _PickButton(
            icon: AppIcons.videocam_outlined,
            label: '拍摄',
            onTap: () => onPick(ImageSource.camera),
          ),
        ],
      );
    }
    final size = _sizeOf(file!);
    return SizedBox(
      width: 100,
      height: 140,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (preview != null && preview!.value.isInitialized)
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: preview!.value.size.width,
                  height: preview!.value.size.height,
                  child: VideoPlayer(preview!),
                ),
              )
            else
              Container(color: AppColors.surfaceHigh),
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(size,
                    style: const TextStyle(fontSize: 10, color: Colors.white)),
              ),
            ),
            Positioned(
              right: 2,
              top: 2,
              child: GestureDetector(
                onTap: () => onPick(ImageSource.gallery),
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const AppIcon(AppIcons.refresh,
                      size: 13, color: Colors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _sizeOf(XFile f) {
    try {
      final bytes = File(f.path).lengthSync();
      if (bytes > 1024 * 1024)
        return '${(bytes / 1024 / 1024).toStringAsFixed(1)}MB';
      return '${(bytes / 1024).toStringAsFixed(0)}KB';
    } catch (_) {
      return '视频';
    }
  }
}

class _PickButton extends StatelessWidget {
  const _PickButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        height: 66,
        decoration: BoxDecoration(
          color: AppColors.surfaceHigh,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AppIcon(icon, size: 20, color: AppColors.textSecondary),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
