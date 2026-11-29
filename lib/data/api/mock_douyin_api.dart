import 'dart:async';
import 'dart:math';

import '../../core/constants.dart';
import '../local/local_store.dart';
import '../models/comment.dart';
import '../models/message.dart';
import '../models/paged.dart';
import '../models/search.dart';
import '../models/user.dart';
import '../models/video.dart';
import 'douyin_api.dart';

/// 离线实现：不联网也能完整体验所有交互，用于验收 UI/手势/状态管理。
/// 所有写操作（点赞、关注、评论、发消息）都在内存里真实生效。
class MockDouyinApi extends DouyinApi {
  MockDouyinApi() {
    _seed();
  }

  final _rand = Random(20241129);
  final Set<String> _liked = {};
  final Set<String> _collected = {};
  final Set<String> _following = {};
  final Map<String, List<Comment>> _comments = {};
  final Map<String, List<MessageItem>> _messages = {};
  late List<VideoItem> _videos;
  late List<User> _authors;
  late List<Conversation> _conversations;
  late List<NotificationItem> _notices;
  int _seq = 1000;

  // ------------------------------------------------------------------ 种子数据

  static const _sampleVideos = [
    'https://media.w3.org/2010/05/sintel/trailer.mp4',
    'https://media.w3.org/2010/05/bunny/trailer.mp4',
    'https://media.w3.org/2010/05/video/movie_300.mp4',
    'https://interactive-examples.mdn.mozilla.net/media/cc0-videos/flower.mp4',
    'https://www.w3schools.com/html/mov_bbb.mp4',
    'https://storage.googleapis.com/gtv-videos-bucket/sample/ForBiggerJoyrides.mp4',
  ];

  static const _descs = [
    '凌晨四点的山下，风把云吹开了。这一刻值得跑一趟 #风景 #日出',
    '老板说这道菜只有三分钟的火候，我拍了三十遍才拍到 #美食 #家常菜',
    '猫：你上班的时候我在家干嘛？答案在这 #猫 #治愈',
    '用三个月把阳台改成小森林，成本不到两千 #改造 #生活',
    '这个转场我练了两周，你就点个赞吧 #剪辑 #卡点',
    '重庆的夜，怎么拍都好看 #citywalk #夜景',
    '第一次做提拉米苏，失败三次后终于成功 #烘焙 #甜品',
    '健身房第 100 天，变化比想象中大 #健身 #自律',
    '爷爷的老手艺，现在会的人不多了 #非遗 #手作',
    '一条视频看懂地铁是怎么掉头的 #科普 #冷知识',
    '暴雨前的十分钟，天空像被打翻的颜料 #天气 #摄影',
    '毕业那天我们唱了这首歌 #青春 #校园',
  ];

  static const _tags = [
    ['风景', '日出'],
    ['美食', '家常菜'],
    ['猫', '治愈'],
    ['改造', '生活'],
    ['剪辑', '卡点'],
    ['citywalk', '夜景'],
    ['烘焙', '甜品'],
    ['健身', '自律'],
    ['非遗', '手作'],
    ['科普', '冷知识'],
    ['天气', '摄影'],
    ['青春', '校园'],
  ];

  void _seed() {
    _authors = List.generate(8, (i) {
      return User(
        uid: 'mock_user_$i',
        secUid: 'MS4wLjABAAAA_mock_$i',
        nickname: const [
          '山野阿枝',
          '厨房里的老张',
          '猫不加班',
          '阳台改造日记',
          '剪辑小疯子',
          '重庆夜行者',
          '甜点研究员',
          '铁馆老李',
        ][i],
        avatar: 'https://picsum.photos/seed/dyavatar$i/200/200',
        signature: const [
          '记录山里的每一天',
          '做了二十年饭，还是爱吃家常菜',
          '三只猫的铲屎官',
          '把家变成想要的样子',
          '卡点剪辑教程更新中',
          '拍城市，也拍人',
          '甜点翻车现场实录',
          '举铁第 1000 天',
        ][i],
        followingCount: 100 + i * 37,
        followerCount: 1200 + i * 5300,
        likeCount: 8000 + i * 12000,
        awemeCount: 20 + i * 6,
      );
    });

    _videos = List.generate(30, (i) {
      final a = _authors[i % _authors.length];
      final d = _descs[i % _descs.length];
      return VideoItem(
        id: 'mock_aweme_$i',
        desc: d,
        playUrl: _sampleVideos[i % _sampleVideos.length],
        cover: 'https://picsum.photos/seed/dy$i/720/1280',
        durationSec: 10 + (i % 5) * 7,
        diggCount: 300 + _rand.nextInt(90000),
        commentCount: 20 + _rand.nextInt(3000),
        shareCount: _rand.nextInt(900),
        collectCount: _rand.nextInt(4000),
        playCount: 10000 + _rand.nextInt(900000),
        author: a,
        musicTitle: const ['原声 - 山野阿枝', '热门 BGM - 夏日', '轻音乐 - 晨光'][i % 3],
        tags: _tags[i % _tags.length],
        createTime: DateTime.now().subtract(Duration(hours: i * 7 + 1)),
      );
    });

    _conversations = List.generate(6, (i) {
      final peer = _authors[i % _authors.length];
      return Conversation(
        sessionId: 'mock_session_$i',
        peer: peer,
        lastText: const [
          '这个转场怎么做的呀？',
          '下次一起去拍日出',
          '猫粮链接发我一下',
          '改造清单求分享',
          '你那个卡点模板能发我吗',
          '晚上出来吃饭？',
        ][i],
        unread: i % 3 == 0 ? _rand.nextInt(5) : 0,
        updateTime: DateTime.now().subtract(Duration(minutes: 5 + i * 47)),
      );
    });

    _notices = List.generate(12, (i) {
      final peer = _authors[i % _authors.length];
      final type = NoticeType.values[i % 4];
      return NotificationItem(
        id: 'notice_$i',
        type: type,
        user: peer,
        text: switch (type) {
          NoticeType.like => '赞了你的作品',
          NoticeType.comment => '评论了你的作品：太好看了吧',
          NoticeType.at => '在评论里提到了你',
          NoticeType.follow => '关注了你',
          NoticeType.system => '你的作品已通过审核',
        },
        cover: 'https://picsum.photos/seed/dyn$i/400/400',
        time: DateTime.now().subtract(Duration(hours: i + 1)),
        unread: i < 4,
      );
    });
  }

  // ------------------------------------------------------------------ 工具

  Future<T> _delay<T>(T value, [int ms = 220]) async {
    await Future<void>.delayed(Duration(milliseconds: ms));
    return value;
  }

  VideoItem _decorate(VideoItem v) => v.copyWith(
        isLiked: _liked.contains(v.id),
        isCollected: _collected.contains(v.id),
        diggCount: v.diggCount + (_liked.contains(v.id) ? 1 : 0),
        author: _following.contains(v.author.uid)
            ? v.author.copyWith(isFollowing: true)
            : v.author,
      );

  PageResult<T> _page<T>(List<T> all, String? cursor, int count) {
    final start = int.tryParse(cursor ?? '0') ?? 0;
    final slice = all.skip(start).take(count).toList();
    final next = start + slice.length;
    return PageResult(
      items: slice,
      cursor: '$next',
      hasMore: next < all.length,
    );
  }

  List<Comment> _commentsOf(VideoItem v) {
    return _comments.putIfAbsent(v.id, () {
      final r = Random(v.id.hashCode);
      final nicknames = ['柚子', '一只鹿', '老陈', '风来了', '小满', '阿树', '不睡觉的猫'];
      return List.generate(8 + r.nextInt(6), (i) {
        final u = User(
          uid: 'c_user_${v.id}_$i',
          nickname: nicknames[i % nicknames.length],
          avatar: 'https://picsum.photos/seed/${v.id}c$i/200/200',
        );
        final replies = i % 3 == 0
            ? List.generate(
                2,
                (k) => Comment(
                  id: '${v.id}_r_${i}_$k',
                  awemeId: v.id,
                  text: const ['同问', '我也是这么做的', '真的绝了', '求教程'][k % 4],
                  user: User(
                    uid: 'c_user_${v.id}_r${i}_$k',
                    nickname: nicknames[(i + k + 2) % nicknames.length],
                    avatar: 'https://picsum.photos/seed/${v.id}cr$i$k/200/200',
                  ),
                  createTime: DateTime.now().subtract(
                    Duration(minutes: 3 * k + 1),
                  ),
                  diggCount: r.nextInt(50),
                ),
              )
            : const <Comment>[];
        return Comment(
          id: '${v.id}_c_$i',
          awemeId: v.id,
          text: const [
            '第一！',
            '这个镜头太顶了',
            '请问这是在哪儿拍的',
            '看饿了',
            '学到了，明天就试',
            '已收藏，谢谢分享',
            '音乐叫什么名字',
            '转发给我闺蜜了',
            '灯光打得真好',
            '支持一下',
          ][i % 10],
          user: u,
          createTime: DateTime.now().subtract(Duration(minutes: i * 13 + 2)),
          diggCount: r.nextInt(3000),
          replyCount: replies.length,
          replies: replies,
        );
      });
    });
  }

  // ------------------------------------------------------------------ 信息流

  @override
  Future<PageResult<VideoItem>> feed({
    required FeedType type,
    String? cursor,
    int count = Const.pageSize,
  }) {
    final source = switch (type) {
      FeedType.following =>
        _videos.where((v) => _following.contains(v.author.uid)).toList(),
      FeedType.friends => _videos.take(6).toList(),
      FeedType.recommend => _videos,
    };
    final p = _page(source, cursor, count);
    return _delay(
      PageResult(
        items: p.items.map(_decorate).toList(),
        cursor: p.cursor,
        hasMore: p.hasMore,
      ),
      320,
    );
  }

  @override
  Future<VideoItem> videoDetail(String awemeId) {
    final v = _videos.firstWhere(
      (e) => e.id == awemeId,
      orElse: () => _videos.first,
    );
    return _delay(_decorate(v));
  }

  // ------------------------------------------------------------------ 互动

  @override
  Future<VideoItem> likeVideo(String awemeId, bool like) {
    if (like) {
      _liked.add(awemeId);
    } else {
      _liked.remove(awemeId);
    }
    return videoDetail(awemeId);
  }

  @override
  Future<VideoItem> collectVideo(String awemeId, bool collect) {
    if (collect) {
      _collected.add(awemeId);
    } else {
      _collected.remove(awemeId);
    }
    return videoDetail(awemeId);
  }

  @override
  Future<Comment> likeComment(String commentId, bool like) async {
    for (final list in _comments.values) {
      for (var i = 0; i < list.length; i++) {
        if (list[i].id == commentId) {
          final c = list[i];
          final updated = c.copyWith(
            isLiked: like,
            diggCount: c.diggCount + (like ? 1 : -1),
          );
          list[i] = updated;
          return _delay(updated, 60);
        }
      }
    }
    throw Exception('评论不存在');
  }

  @override
  Future<User> followUser(String uid, bool follow) async {
    if (follow) {
      _following.add(uid);
    } else {
      _following.remove(uid);
    }
    final u = _authors.firstWhere(
      (e) => e.uid == uid,
      orElse: () => _authors.first,
    );
    return _delay(u.copyWith(isFollowing: follow), 120);
  }

  @override
  Future<void> report(String targetId, String reason) => _delay(null, 150);

  @override
  Future<void> notInterested(String awemeId) async {
    _videos.removeWhere((v) => v.id == awemeId);
    await _delay(null, 120);
  }

  // ------------------------------------------------------------------ 评论

  @override
  Future<PageResult<Comment>> comments(String awemeId, {String? cursor}) {
    final v = _videos.firstWhere(
      (e) => e.id == awemeId,
      orElse: () => _videos.first,
    );
    final p = _page(_commentsOf(v), cursor, 20);
    return _delay(p, 260);
  }

  @override
  Future<PageResult<Comment>> replies(
    String awemeId,
    String commentId, {
    String? cursor,
  }) {
    final video = _videos.firstWhere(
      (e) => e.id == awemeId,
      orElse: () => _videos.first,
    );
    final all = _commentsOf(video);
    final idx = all.indexWhere((c) => c.id == commentId);
    final replies = idx >= 0 ? all[idx].replies : const <Comment>[];
    return _delay(_page<Comment>(replies, cursor, 20));
  }

  @override
  Future<Comment> postComment(
    String awemeId,
    String text, {
    String? replyToCid,
  }) async {
    final v = _videos.firstWhere(
      (e) => e.id == awemeId,
      orElse: () => _videos.first,
    );
    final c = Comment(
      id: 'local_${_seq++}',
      awemeId: awemeId,
      text: text,
      user: _meUser,
      createTime: DateTime.now(),
    );
    _commentsOf(v).insert(0, c);
    return _delay(c, 180);
  }

  @override
  Future<void> deleteComment(String awemeId, String cid) async {
    _comments[awemeId]?.removeWhere((c) => c.id == cid);
    await _delay(null, 100);
  }

  // ------------------------------------------------------------------ 搜索

  @override
  Future<List<SuggestItem>> suggest(String keyword) {
    if (keyword.trim().isEmpty) return _delay(const <SuggestItem>[], 80);
    final words = <String>[
      '$keyword 教程',
      '$keyword 怎么做',
      '$keyword 合集',
      '$keyword 现场',
      '$keyword 翻车',
    ];
    return _delay(words.map((w) => SuggestItem(word: w)).toList(), 120);
  }

  @override
  Future<List<HotBoardItem>> hotBoard() {
    final words = [
      '秋天的第一杯奶茶',
      '地铁掉头原理',
      '阳台改造成本',
      '猫咪的一天',
      '卡点转场教程',
      '重庆夜景机位',
      '提拉米苏零失败',
      '健身第100天',
      '非遗手艺人',
      '暴雨前的天空',
      '毕业季合唱',
      '家常菜三分钟',
    ];
    return _delay(
      List.generate(words.length, (i) {
        return HotBoardItem(
          rank: i + 1,
          word: words[i],
          heat: 900000 - i * 61000,
          tag: i == 0 ? '爆' : (i < 3 ? '热' : (i < 6 ? '新' : null)),
        );
      }),
      150,
    );
  }

  @override
  Future<PageResult<VideoItem>> searchVideos(String keyword, {String? cursor}) {
    final kw = keyword.trim();
    final hit = _videos
        .where(
          (v) =>
              kw.isEmpty ||
              v.desc.contains(kw) ||
              v.tags.any((t) => t.contains(kw)) ||
              v.author.nickname.contains(kw),
        )
        .toList();
    final p = _page(hit, cursor, 10);
    return _delay(
      PageResult(
        items: p.items.map(_decorate).toList(),
        cursor: p.cursor,
        hasMore: p.hasMore,
      ),
      260,
    );
  }

  @override
  Future<PageResult<User>> searchUsers(String keyword, {String? cursor}) {
    final kw = keyword.trim();
    final hit = _authors
        .where(
          (u) =>
              kw.isEmpty || u.nickname.contains(kw) || u.signature.contains(kw),
        )
        .map(
          (u) => _following.contains(u.uid) ? u.copyWith(isFollowing: true) : u,
        )
        .toList();
    return _delay(_page(hit, cursor, 10), 200);
  }

  // ------------------------------------------------------------------ 用户

  final User _meUser = const User(
    uid: 'mock_me',
    secUid: 'MS4wLjABAAAA_mock_me',
    nickname: '抖影体验官',
    avatar: 'https://picsum.photos/seed/dyme/200/200',
    signature: '用第三方客户端，看更干净的信息流',
    followingCount: 128,
    followerCount: 3421,
    likeCount: 12900,
    awemeCount: 12,
  );

  @override
  Future<User> me() async {
    final patch = await LocalStore.instance.profileOverride();
    if (patch.isEmpty) return _delay(_me);
    return _delay(_me.copyWithProfile(patch));
  }

  User get _me => _meUser;

  @override
  Future<PageResult<User>> followers(String uid, {String? cursor}) =>
      _delay(_page(_authors.reversed.toList(), cursor, 20), 200);

  @override
  Future<PageResult<User>> following(String uid, {String? cursor}) =>
      _delay(_page(_authors.take(5).toList(), cursor, 20), 200);

  @override
  Future<User> updateProfile({
    String? nickname,
    String? signature,
    String? avatar,
  }) async {
    final patch = <String, String>{
      if (nickname != null) 'nickname': nickname,
      if (signature != null) 'signature': signature,
      if (avatar != null) 'avatar': avatar,
    };
    await LocalStore.instance.saveProfileOverride(patch);
    return me();
  }

  @override
  Future<User> userProfile(String uid) {
    if (uid == _meUser.uid) return _delay(_meUser);
    final u = _authors.firstWhere(
      (e) => e.uid == uid,
      orElse: () => _authors.first,
    );
    return _delay(
      _following.contains(uid) ? u.copyWith(isFollowing: true) : u,
      200,
    );
  }

  @override
  Future<PageResult<VideoItem>> userVideos(
    String uid, {
    UserFeedTab tab = UserFeedTab.post,
    String? cursor,
  }) {
    final List<VideoItem> source;
    switch (tab) {
      case UserFeedTab.post:
        source = uid == _meUser.uid
            ? _videos.take(12).toList()
            : _videos.where((v) => v.author.uid == uid).toList();
      case UserFeedTab.liked:
        source = _videos.where((v) => _liked.contains(v.id)).toList();
      case UserFeedTab.collect:
        source = _videos.where((v) => _collected.contains(v.id)).toList();
      case UserFeedTab.private:
        source = _videos.take(3).toList();
    }
    final p = _page(source, cursor, 9);
    return _delay(
      PageResult(
        items: p.items.map(_decorate).toList(),
        cursor: p.cursor,
        hasMore: p.hasMore,
      ),
      220,
    );
  }

  // ------------------------------------------------------------------ 消息

  @override
  Future<PageResult<Conversation>> conversations({String? cursor}) =>
      _delay(_page(_conversations, cursor, 20), 200);

  @override
  Future<PageResult<MessageItem>> messages(String sessionId, {String? cursor}) {
    final list = _messages.putIfAbsent(sessionId, () {
      final peer = _conversations
          .firstWhere(
            (c) => c.sessionId == sessionId,
            orElse: () => _conversations.first,
          )
          .peer;
      return [
        MessageItem(
          id: '${sessionId}_m0',
          sessionId: sessionId,
          fromMe: false,
          text: '在吗？看你拍的日出特别好看',
          time: DateTime.now().subtract(const Duration(minutes: 42)),
        ),
        MessageItem(
          id: '${sessionId}_m1',
          sessionId: sessionId,
          fromMe: true,
          text: '在的，那天四点就上山了',
          time: DateTime.now().subtract(const Duration(minutes: 40)),
        ),
        MessageItem(
          id: '${sessionId}_m2',
          sessionId: sessionId,
          fromMe: false,
          text: '用的什么机器？想跟着试试',
          time: DateTime.now().subtract(const Duration(minutes: 12)),
        ),
        MessageItem(
          id: '${sessionId}_m3',
          sessionId: sessionId,
          fromMe: false,
          text: '对了，${peer.nickname}说下次一起去',
          time: DateTime.now().subtract(const Duration(minutes: 3)),
        ),
      ];
    });
    return _delay(_page(list, cursor, 20), 160);
  }

  @override
  Future<MessageItem> sendMessage(String sessionId, String text) async {
    final m = MessageItem(
      id: '${sessionId}_${_seq++}',
      sessionId: sessionId,
      fromMe: true,
      text: text,
      time: DateTime.now(),
    );
    _messages.putIfAbsent(sessionId, () => []).add(m);
    // 假装对方回一句
    Future<void>.delayed(const Duration(milliseconds: 1200), () {
      _messages[sessionId]?.add(
        MessageItem(
          id: '${sessionId}_${_seq++}',
          sessionId: sessionId,
          fromMe: false,
          text: const ['收到～', '好的好的', '学习了', '哈哈哈可以'][_rand.nextInt(4)],
          time: DateTime.now(),
        ),
      );
    });
    return _delay(m, 80);
  }

  @override
  Future<List<NotificationItem>> notifications({NoticeType? type}) {
    final list = type == null
        ? _notices
        : _notices.where((n) => n.type == type).toList();
    return _delay(list, 180);
  }

  // ------------------------------------------------------------------ 发布

  @override
  Future<VideoItem> publish({
    required String localPath,
    required String caption,
    required List<String> tags,
    String? musicTitle,
    bool isPrivate = false,
  }) async {
    final v = VideoItem(
      id: 'local_${_seq++}',
      desc: caption,
      playUrl: localPath.isEmpty ? _sampleVideos.first : localPath,
      cover: 'https://picsum.photos/seed/publish$_seq/720/1280',
      author: _meUser,
      musicTitle: musicTitle,
      tags: tags,
      createTime: DateTime.now(),
    );
    if (!isPrivate) _videos.insert(0, v);
    return _delay(v, 600);
  }
}
