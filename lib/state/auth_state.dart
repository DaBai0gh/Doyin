import 'package:flutter/foundation.dart';

import '../data/api/cookie_provider.dart';
import '../data/local/local_store.dart';

/// 登录态。
///
/// 以前这里只记一个布尔标记，App 冷启动或 WebView 里登录成功之后，
/// 标记和真实 cookie 会对不上——表现就是「个人主页能拉到资料，但消息/作品
/// 报未登录、保存资料返回 status_code=8」。
///
/// 现在以 **cookie 为准**：sessionid / sessionid_ss / sid_tt 任一存在即已登录，
/// 本地标记只是缓存，每次启动都用 CookieProvider 里的 cookie 重新判定。
class AuthState extends ChangeNotifier {
  static const _kNick = 'login_nickname';

  bool _loggedIn = false;
  String nickname = '';
  bool ready = false;

  bool get loggedIn => _loggedIn;

  /// 冷启动：先用缓存 cookie 判定，再按需从 WebView 刷新一次
  Future<void> load({bool fromWebView = false}) async {
    if (fromWebView) {
      try {
        await CookieProvider.instance.refreshFromWebView();
      } catch (_) {}
    }
    _loggedIn = CookieProvider.instance.hasSession;
    nickname = (await LocalStore.instance.getText(_kNick)) ?? '';
    ready = true;
    notifyListeners();
  }

  /// 重新判定一次（登录页成功后、或任何怀疑状态不一致的地方调用）
  Future<void> refresh({bool fromWebView = false}) async {
    if (fromWebView) {
      try {
        await CookieProvider.instance.refreshFromWebView();
      } catch (_) {}
    }
    final next = CookieProvider.instance.hasSession;
    if (next != _loggedIn) {
      _loggedIn = next;
      notifyListeners();
    } else {
      // 状态没变也要通知，资料可能变了
      notifyListeners();
    }
  }

  Future<void> markLoggedIn({String? nick}) async {
    await CookieProvider.instance.refreshFromWebView();
    _loggedIn = CookieProvider.instance.hasSession;
    if (nick != null && nick.isNotEmpty) nickname = nick;
    if (nickname.isNotEmpty)
      await LocalStore.instance.setText(_kNick, nickname);
    ready = true;
    notifyListeners();
  }

  /// 退出登录：cookie 连带 WebView 一起清，再置未登录
  Future<bool> logout() async {
    final webCleared = await CookieProvider.instance.clear();
    _loggedIn = false;
    nickname = '';
    await LocalStore.instance.setText(_kNick, '');
    notifyListeners();
    return webCleared;
  }

  /// 诊断字符串，给设置页/日志用
  Future<String> describeSession() => CookieProvider.instance.describeSession();
}
