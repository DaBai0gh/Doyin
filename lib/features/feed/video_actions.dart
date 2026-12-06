import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/api/cookie_provider.dart';
import '../../data/api/device_bridge.dart';
import '../../data/models/video.dart';
import '../../state/video_pool.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/liquid_glass.dart';
import 'ai_summary_sheet.dart';

String videoLink(VideoItem video) => 'https://www.douyin.com/video/${video.id}';

Future<void> _perform(BuildContext context, Future<void> Function() action,
    {String? message}) async {
  try {
    await action();
    if (context.mounted && message != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('这次操作没有完成，请稍后重试')),
      );
    }
  }
}

Future<void> showVideoShare(BuildContext context, VideoItem video) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) => LiquidGlassSheet(
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Text(video.desc.isEmpty ? '分享作品' : video.desc,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w600)),
            ),
            _action(sheet, AppIcons.share, '分享给朋友', '选择微信、QQ或其他应用', 'share'),
            _action(sheet, AppIcons.content_copy, '复制链接', '复制作品的抖音链接', 'copy'),
            _action(sheet, AppIcons.download_outlined, '下载视频', '由系统下载管理器处理',
                'download'),
            _action(sheet, AppIcons.open_in_new, '在抖音中打开', '查看原作品', 'open'),
            const SizedBox(height: 12),
          ]),
        ),
      ),
    ),
  );
  if (!context.mounted || choice == null) return;
  switch (choice) {
    case 'share':
      await _perform(context,
          () => DeviceBridge.shareText('${video.desc}\n${videoLink(video)}'));
      break;
    case 'copy':
      await _perform(context,
          () => Clipboard.setData(ClipboardData(text: videoLink(video))),
          message: '链接已复制');
      break;
    case 'download':
      if (video.playUrl.isEmpty) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('这个作品暂时没有下载地址')));
        return;
      }
      await _perform(context, () async {
        final task = await DeviceBridge.downloadVideo(
            video.playUrl, video.id, CookieProvider.ua);
        if (task == null) throw StateError('No download task');
      }, message: '已加入系统下载，结果请查看下载通知');
      break;
    case 'open':
      await _perform(context, () => DeviceBridge.openUrl(videoLink(video)));
      break;
  }
}

Future<void> showVideoMenu(BuildContext context, VideoItem video,
    {Future<void> Function()? onNotInterested}) async {
  final settings = context.read<PlaySettings>();
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: Colors.transparent,
    builder: (sheet) => LiquidGlassSheet(
      child: SafeArea(
        child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('播放与作品',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(spacing: 8, children: [
              for (final speed in [0.5, 1.0, 1.5, 2.0])
                ChoiceChip(
                    showCheckmark: false,
                    label: Text('${speed == 1.0 ? '1' : speed}×'),
                    selected: settings.speed == speed,
                    onSelected: (_) => Navigator.pop(sheet, 'speed:$speed')),
            ]),
          ),
          const SizedBox(height: 8),
          _action(
              sheet,
              settings.muted ? AppIcons.volume_up : AppIcons.volume_off,
              settings.muted ? '打开声音' : '静音',
              '只影响 Traces 播放',
              'mute'),
          _action(
              sheet, AppIcons.info_outline, 'AI 总结', '看文案和评论提炼要点', 'summary'),
          _action(sheet, AppIcons.share, '分享作品', '分享、复制链接或下载', 'share'),
          if (onNotInterested != null)
            _action(sheet, AppIcons.thumb_down_alt_outlined, '不感兴趣',
                '本次浏览不再显示这条作品', 'hide'),
          _action(
              sheet, AppIcons.flag_outlined, '举报作品', '打开抖音原作品进行举报', 'report'),
          const SizedBox(height: 12),
        ])),
      ),
    ),
  );
  if (!context.mounted || choice == null) return;
  if (choice.startsWith('speed:')) {
    await settings.setSpeed(double.parse(choice.substring(6)));
  } else if (choice == 'mute') {
    await settings.setMuted(!settings.muted);
  } else if (choice == 'summary') {
    // 等菜单收起再弹下一个面板，避免 Navigator 锁定时报错
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (context.mounted) await showAiSummary(context, video);
  } else if (choice == 'share') {
    await showVideoShare(context, video);
  } else if (choice == 'hide') {
    await onNotInterested?.call();
  } else if (choice == 'report') {
    await _perform(context, () => DeviceBridge.openUrl(videoLink(video)));
  }
}

Widget _action(BuildContext sheet, String icon, String title, String subtitle,
        String value) =>
    ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      leading: AppIcon(icon, size: 24),
      title: Text(title, style: const TextStyle(fontSize: 16)),
      subtitle: Text(subtitle,
          style: const TextStyle(fontSize: 13, color: Color(0xFFB9B9C0))),
      onTap: () => Navigator.pop(sheet, value),
    );
