import 'package:flutter/foundation.dart';

@immutable
class User {
  final String uid;
  final String secUid;
  final String nickname;
  final String avatar;
  final String signature;
  final int followingCount;
  final int followerCount;
  final int likeCount;
  final int awemeCount;
  final bool isFollowing;
  final String? uniqueId;

  const User({
    required this.uid,
    required this.nickname,
    required this.avatar,
    this.secUid = '',
    this.signature = '',
    this.followingCount = 0,
    this.followerCount = 0,
    this.likeCount = 0,
    this.awemeCount = 0,
    this.isFollowing = false,
    this.uniqueId,
  });

  User copyWith({bool? isFollowing, int? followerCount}) => User(
        uid: uid,
        secUid: secUid,
        nickname: nickname,
        avatar: avatar,
        signature: signature,
        followingCount: followingCount,
        followerCount: followerCount ?? this.followerCount,
        likeCount: likeCount,
        awemeCount: awemeCount,
        isFollowing: isFollowing ?? this.isFollowing,
        uniqueId: uniqueId,
      );

  /// 用本地覆盖（昵称/签名/头像）生成新对象
  User copyWithProfile(Map<String, String> patch) => User(
        uid: uid,
        secUid: secUid,
        nickname: patch['nickname'] ?? nickname,
        avatar: patch['avatar'] ?? avatar,
        signature: patch['signature'] ?? signature,
        followingCount: followingCount,
        followerCount: followerCount,
        likeCount: likeCount,
        awemeCount: awemeCount,
        isFollowing: isFollowing,
        uniqueId: uniqueId,
      );

  factory User.fromJson(Map<String, dynamic> j) => User(
        uid: '${j['uid'] ?? j['sec_uid'] ?? ''}',
        secUid: '${j['sec_uid'] ?? ''}',
        nickname: '${j['nickname'] ?? ''}',
        avatar: '${j['avatar'] ?? j['avatar_thumb'] ?? ''}',
        signature: '${j['signature'] ?? ''}',
        followingCount: (j['following_count'] as num?)?.toInt() ?? 0,
        followerCount: (j['follower_count'] as num?)?.toInt() ?? 0,
        likeCount: (j['total_favorited'] as num?)?.toInt() ?? 0,
        awemeCount: (j['aweme_count'] as num?)?.toInt() ?? 0,
        isFollowing: j['is_following'] == 1 || j['is_following'] == true,
        uniqueId: j['unique_id']?.toString(),
      );
}
