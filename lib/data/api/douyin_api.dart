import '../../core/constants.dart';
import '../models/comment.dart';
import '../models/message.dart';
import '../models/paged.dart';
import '../models/live.dart';
import '../models/search.dart';
import '../models/user.dart';
import '../models/video.dart';

/// 数据源统一抽象：mock 与真实实现都实现它，UI 完全无感切换。
///
/// 实现方在登录态失效时应抛 `DouyinAuthException`（见 dio_douyin_api.dart），
/// 其他失败抛 `DouyinException`；UI 只需要区分这两类。
abstract class DouyinApi {
  // ---------- 信息流 ----------
  Future<PageResult<VideoItem>> feed({
    required FeedType type,
    String? cursor,
    int count = 10,
  });

  /// 单条视频详情（沉浸页 / 深链进入）
  Future<VideoItem> videoDetail(String awemeId);

  // ---------- 互动 ----------
  Future<VideoItem> likeVideo(String awemeId, bool like);
  Future<VideoItem> collectVideo(String awemeId, bool collect);
  Future<Comment> likeComment(String commentId, bool like);
  Future<User> followUser(String uid, bool follow);
  Future<void> report(String targetId, String reason);
  Future<void> notInterested(String awemeId);

  // ---------- 评论 ----------
  Future<PageResult<Comment>> comments(String awemeId, {String? cursor});
  Future<PageResult<Comment>> replies(
    String awemeId,
    String commentId, {
    String? cursor,
  });
  Future<Comment> postComment(
    String awemeId,
    String text, {
    String? replyToCid,
  });
  Future<void> deleteComment(String awemeId, String cid);

  // ---------- 搜索 ----------
  Future<List<SuggestItem>> suggest(String keyword);
  Future<List<HotBoardItem>> hotBoard();
  Future<PageResult<VideoItem>> searchVideos(String keyword, {String? cursor});
  Future<PageResult<User>> searchUsers(String keyword, {String? cursor});

  // ---------- 用户 ----------
  Future<User> me();
  Future<User> userProfile(String uid);
  Future<PageResult<VideoItem>> userVideos(
    String uid, {
    UserFeedTab tab = UserFeedTab.post,
    String? cursor,
  });

  // ---------- 消息 ----------
  Future<PageResult<Conversation>> conversations({String? cursor});
  Future<PageResult<MessageItem>> messages(String sessionId, {String? cursor});
  Future<MessageItem> sendMessage(String sessionId, String text);
  Future<List<NotificationItem>> notifications({NoticeType? type});

  // ---------- 社交关系 / 资料（默认空实现，子类按需覆盖） ----------
  Future<PageResult<User>> followers(String uid, {String? cursor}) =>
      Future.error(UnsupportedError('当前数据源暂不支持粉丝列表'));

  Future<PageResult<User>> following(String uid, {String? cursor}) =>
      Future.error(UnsupportedError('当前数据源暂不支持关注列表'));

  Future<User> updateProfile({
    String? nickname,
    String? signature,
    String? avatar,
  }) =>
      Future.error(UnsupportedError('当前数据源暂不支持修改资料'));

  /// 我的收藏列表
  Future<PageResult<VideoItem>> collectVideos({String? cursor}) =>
      Future.error(UnsupportedError('当前数据源暂不支持收藏列表'));

  /// 直播广场
  Future<List<LiveRoom>> liveFeed({int count = 10}) =>
      Future.error(UnsupportedError('当前数据源暂不支持直播列表'));

  // ---------- 发布 ----------
  Future<VideoItem> publish({
    required String localPath,
    required String caption,
    required List<String> tags,
    String? musicTitle,
    bool isPrivate = false,
  });
}

/// 个人主页 Tab
enum UserFeedTab { post, liked, collect, private }
