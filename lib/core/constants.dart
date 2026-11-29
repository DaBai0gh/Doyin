/// 全局常量与能力清单。
///
/// 这里把「抖音里能干的事」逐条映射成本客户端的模块，
/// 便于对照补齐（详见 docs/FEATURES.md）。
class Const {
  Const._();

  static const String appName = '抖影';
  static const String appSlogan = '记录美好生活 · 第三方版';

  /// 单页请求条数
  static const int pageSize = 10;

  /// 提前预加载的后台视频数（当前页前后各 1）
  static const int preloadAhead = 1;

  /// 视频同时存活的播放器上限（省内存的关键）
  static const int maxAlivePlayers = 3;

  /// 长按倍速
  static const double longPressSpeed = 2.0;

  /// 双击点赞动画时长
  static const Duration doubleTapLikeAnim = Duration(milliseconds: 700);
}

/// 首页信息流类型
enum FeedType { recommend, following, friends }
