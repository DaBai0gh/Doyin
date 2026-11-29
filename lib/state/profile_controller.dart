import 'package:flutter/foundation.dart';

import '../data/api/douyin_api.dart';
import '../data/models/user.dart';
import '../data/models/video.dart';

/// 个人主页：资料 + 四个 Tab 的作品列表
class ProfileController extends ChangeNotifier {
  ProfileController({required this.api, required this.uid});

  final DouyinApi api;
  final String uid;

  User? user;
  bool loading = false;
  UserFeedTab tab = UserFeedTab.post;

  final Map<UserFeedTab, List<VideoItem>> _lists = {};
  final Map<UserFeedTab, bool> _more = {};
  final Map<UserFeedTab, String?> _cursor = {};
  final Set<UserFeedTab> _loadingTab = {};

  List<VideoItem> get currentList => _lists[tab] ?? const [];
  bool get tabLoading => _loadingTab.contains(tab);
  bool get hasMore => _more[tab] ?? true;

  Future<void> loadProfile() async {
    loading = true;
    notifyListeners();
    try {
      user = await api.userProfile(uid);
    } catch (_) {
      // 保留原值
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<void> setTab(UserFeedTab t) async {
    tab = t;
    notifyListeners();
    if ((_lists[t] ?? const []).isEmpty) await loadTab();
  }

  Future<void> loadTab({bool more = false}) async {
    if (_loadingTab.contains(tab)) return;
    if (more && !(_more[tab] ?? true)) return;
    _loadingTab.add(tab);
    notifyListeners();
    try {
      final page = await api.userVideos(
        uid,
        tab: tab,
        cursor: more ? _cursor[tab] : null,
      );
      final list = _lists.putIfAbsent(tab, () => []);
      if (!more) list.clear();
      list.addAll(page.items);
      _cursor[tab] = page.cursor;
      _more[tab] = page.hasMore;
    } catch (_) {
      _more[tab] = false;
    } finally {
      _loadingTab.remove(tab);
      notifyListeners();
    }
  }

  Future<void> toggleFollow() async {
    final u = user;
    if (u == null) return;
    final target = !u.isFollowing;
    user = u.copyWith(
      isFollowing: target,
      followerCount: u.followerCount + (target ? 1 : -1),
    );
    notifyListeners();
    try {
      user = await api.followUser(u.uid, target);
      notifyListeners();
    } catch (_) {
      user = u;
      notifyListeners();
    }
  }
}
