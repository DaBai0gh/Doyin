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

  /// 直播间是否还在播（接口给了就用，没给按 true 处理，别自己编状态）
  final bool living;

  /// 直播间状态文案（例如「已结束」），没有就是空
  final String statusText;

  const LiveRoom({
    required this.id,
    required this.title,
    required this.cover,
    required this.nickname,
    required this.avatar,
    this.online = 0,
    this.hlsUrl,
    this.flvUrl,
    this.living = true,
    this.statusText = '',
  });

  LiveRoom copyWith({String? hlsUrl, bool? living, String? statusText}) =>
      LiveRoom(
        id: id,
        title: title,
        cover: cover,
        nickname: nickname,
        avatar: avatar,
        online: online,
        hlsUrl: hlsUrl ?? this.hlsUrl,
        flvUrl: flvUrl,
        living: living ?? this.living,
        statusText: statusText ?? this.statusText,
      );

  /// 优先 HLS，video_player 播不了 flv
  String? get playUrl => hlsUrl ?? null;
}
