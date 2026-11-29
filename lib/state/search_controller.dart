import 'package:flutter/foundation.dart';

import '../data/api/douyin_api.dart';
import '../data/models/search.dart';
import '../data/models/user.dart';
import '../data/models/video.dart';

enum SearchTab { video, user }

/// 搜索：热搜榜、联想词、结果（视频/用户）
class DiscoverController extends ChangeNotifier {
  DiscoverController({required this.api});

  final DouyinApi api;

  final List<HotBoardItem> hot = [];
  final List<SuggestItem> suggests = [];
  final List<VideoItem> videos = [];
  final List<User> users = [];

  String keyword = '';
  SearchTab tab = SearchTab.video;
  bool loadingHot = false;
  bool searching = false;
  bool _more = true;
  String? _cursor;
  final List<String> history = [];

  /// 未登录时抖音拒绝搜索（status_code 2483），这时用热榜词兜底
  bool needLogin = false;

  Future<void> loadHot() async {
    if (hot.isNotEmpty || loadingHot) return;
    loadingHot = true;
    notifyListeners();
    try {
      hot.addAll(await api.hotBoard());
    } catch (_) {
      // 忽略：热搜拿不到不影响搜索
    } finally {
      loadingHot = false;
      notifyListeners();
    }
  }

  Future<void> onInput(String v) async {
    keyword = v;
    try {
      final s = await api.suggest(v);
      suggests
        ..clear()
        ..addAll(s);
    } catch (_) {
      suggests.clear();
    }
    notifyListeners();
  }

  void setTab(SearchTab t) {
    if (tab == t) return;
    tab = t;
    notifyListeners();
  }

  Future<void> search(String v) async {
    final kw = v.trim();
    if (kw.isEmpty) return;
    keyword = kw;
    if (!history.contains(kw)) history.insert(0, kw);
    if (history.length > 12) history.removeLast();
    searching = true;
    _more = true;
    _cursor = null;
    videos.clear();
    users.clear();
    suggests.clear();
    notifyListeners();
    try {
      final vp = await api.searchVideos(kw);
      videos.addAll(vp.items);
      _cursor = vp.cursor;
      _more = vp.hasMore;
      final up = await api.searchUsers(kw);
      users.addAll(up.items);
      needLogin = false;
    } catch (e) {
      // 2483 = 未登录，抖音不让搜
      needLogin = '$e'.contains('2483') || '$e'.contains('登录');
    } finally {
      searching = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (searching || !_more) return;
    searching = true;
    notifyListeners();
    try {
      final vp = await api.searchVideos(keyword, cursor: _cursor);
      videos.addAll(vp.items);
      _cursor = vp.cursor;
      _more = vp.hasMore;
    } catch (_) {
      _more = false;
    } finally {
      searching = false;
      notifyListeners();
    }
  }

  void clear() {
    keyword = '';
    suggests.clear();
    videos.clear();
    users.clear();
    notifyListeners();
  }
}
