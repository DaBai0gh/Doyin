import 'package:flutter/foundation.dart';

@immutable
class LiveRoom {
  final String id;
  final String title;
  final String cover;
  final String nickname;
  final String avatar;
  final int online;
  final String? hlsUrl;
  final String? flvUrl;

  const LiveRoom({
    required this.id,
    required this.title,
    required this.cover,
    required this.nickname,
    required this.avatar,
    this.online = 0,
    this.hlsUrl,
    this.flvUrl,
  });

  /// 优先 HLS，video_player 播不了 flv
  String? get playUrl => hlsUrl ?? null;
}
