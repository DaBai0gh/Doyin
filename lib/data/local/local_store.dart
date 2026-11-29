import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import '../models/video.dart';

/// 一条观看/草稿记录（只存必要字段，避免把整个列表塞进本地）
class LocalEntry {
  final String id;
  final String cover;
  final String desc;
  final String authorName;
  final String playUrl;
  final DateTime time;
  final bool isDraft;
  final String? caption;

  const LocalEntry({
    required this.id,
    required this.cover,
    required this.desc,
    required this.authorName,
    required this.playUrl,
    required this.time,
    this.isDraft = false,
    this.caption,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'cover': cover,
        'desc': desc,
        'author': authorName,
        'play': playUrl,
        'time': time.millisecondsSinceEpoch,
        'draft': isDraft,
        'caption': caption,
      };

  factory LocalEntry.fromJson(Map<String, dynamic> j) => LocalEntry(
        id: '${j['id'] ?? ''}',
        cover: '${j['cover'] ?? ''}',
        desc: '${j['desc'] ?? ''}',
        authorName: '${j['author'] ?? ''}',
        playUrl: '${j['play'] ?? ''}',
        time: DateTime.fromMillisecondsSinceEpoch(
            (j['time'] as num?)?.toInt() ?? 0),
        isDraft: j['draft'] == true,
        caption: j['caption']?.toString(),
      );

  VideoItem toVideo() => VideoItem(
        id: id,
        desc: desc,
        playUrl: playUrl,
        cover: cover,
        author: User(uid: '', nickname: authorName, avatar: ''),
        createTime: time,
      );
}

/// 草稿箱 / 观看历史 / 本地设置，全部走 SharedPreferences。
class LocalStore {
  LocalStore._();
  static final LocalStore instance = LocalStore._();

  static const _kHistory = 'local_history_v1';
  static const _kDrafts = 'local_drafts_v1';
  static const _kProfile = 'local_profile_v1';

  SharedPreferences? _prefs;

  Future<SharedPreferences> get _p async =>
      _prefs ??= await SharedPreferences.getInstance();

  Future<List<LocalEntry>> _read(String key) async {
    final p = await _p;
    final raw = p.getString(key);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
      return list.map(LocalEntry.fromJson).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _write(String key, List<LocalEntry> list) async {
    final p = await _p;
    await p.setString(key, jsonEncode(list.map((e) => e.toJson()).toList()));
  }

  // ---------- 观看历史 ----------
  Future<List<LocalEntry>> history() => _read(_kHistory);

  Future<void> addHistory(VideoItem v) async {
    final list = await _read(_kHistory);
    list.removeWhere((e) => e.id == v.id);
    list.insert(
      0,
      LocalEntry(
        id: v.id,
        cover: v.cover,
        desc: v.desc,
        authorName: v.author.nickname,
        playUrl: v.playUrl,
        time: DateTime.now(),
      ),
    );
    if (list.length > 200) list.removeRange(200, list.length);
    await _write(_kHistory, list);
  }

  Future<void> clearHistory() => _write(_kHistory, []);

  // ---------- 草稿箱 ----------
  Future<List<LocalEntry>> drafts() => _read(_kDrafts);

  Future<void> saveDraft({
    required String caption,
    List<String> tags = const [],
  }) async {
    final list = await _read(_kDrafts);
    list.insert(
      0,
      LocalEntry(
        id: 'draft_${DateTime.now().millisecondsSinceEpoch}',
        cover: '',
        desc: tags.isEmpty ? '' : tags.map((e) => '#$e').join(' '),
        authorName: '',
        playUrl: '',
        time: DateTime.now(),
        isDraft: true,
        caption: caption,
      ),
    );
    await _write(_kDrafts, list);
  }

  Future<void> removeDraft(String id) async {
    final list = await _read(_kDrafts);
    list.removeWhere((e) => e.id == id);
    await _write(_kDrafts, list);
  }

  // ---------- 桥地址 ----------
  static const _kBridge = 'bridge_url';

  Future<String?> bridgeUrl() async => (await _p).getString(_kBridge);

  Future<void> setBridgeUrl(String url) async =>
      (await _p).setString(_kBridge, url.trim());

  // ---------- 开关类设置 ----------
  Future<bool> getBool(String key, {bool fallback = false}) async {
    final p = await _p;
    return p.getBool('setting_$key') ?? fallback;
  }

  Future<String?> getText(String key) async =>
      (await _p).getString('setting_$key');

  Future<void> setText(String key, String value) async =>
      (await _p).setString('setting_$key', value);

  Future<void> setBool(String key, bool value) async {
    final p = await _p;
    await p.setBool('setting_$key', value);
  }

  Future<void> clearDrafts() => _write(_kDrafts, []);

  // ---------- 本地资料 ----------
  Future<Map<String, String>> profileOverride() async {
    final p = await _p;
    final raw = p.getString(_kProfile);
    if (raw == null) return {};
    try {
      return Map<String, String>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<void> saveProfileOverride(Map<String, String> patch) async {
    final p = await _p;
    final cur = await profileOverride();
    cur.addAll(patch);
    await p.setString(_kProfile, jsonEncode(cur));
  }
}
