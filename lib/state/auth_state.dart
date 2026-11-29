import 'package:flutter/foundation.dart';

import '../data/local/local_store.dart';

/// 登录态。cookie 在桥那边，这里只记一个标记和展示用的资料。
class AuthState extends ChangeNotifier {
  static const _kFlag = 'logged_in';
  static const _kNick = 'login_nickname';

  bool loggedIn = false;
  String nickname = '';
  bool ready = false;

  Future<void> load() async {
    loggedIn = await LocalStore.instance.getBool(_kFlag);
    nickname = (await LocalStore.instance.getText(_kNick)) ?? '';
    ready = true;
    notifyListeners();
  }

  Future<void> markLoggedIn({String? nick}) async {
    loggedIn = true;
    if (nick != null && nick.isNotEmpty) nickname = nick;
    await LocalStore.instance.setBool(_kFlag, true);
    if (nickname.isNotEmpty)
      await LocalStore.instance.setText(_kNick, nickname);
    notifyListeners();
  }

  Future<void> logout() async {
    loggedIn = false;
    nickname = '';
    await LocalStore.instance.setBool(_kFlag, false);
    await LocalStore.instance.setText(_kNick, '');
    notifyListeners();
  }
}
