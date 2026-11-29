import 'package:flutter/foundation.dart';

/// 热搜榜条目
@immutable
class HotBoardItem {
  final int rank;
  final String word;
  final int heat;
  final String? tag; // 新 / 热 / 爆

  const HotBoardItem({
    required this.rank,
    required this.word,
    this.heat = 0,
    this.tag,
  });
}

/// 搜索联想词
@immutable
class SuggestItem {
  final String word;
  final String? hint;

  const SuggestItem({required this.word, this.hint});

  factory SuggestItem.fromJson(Map<String, dynamic> j) => SuggestItem(
        word: '${j['word'] ?? j['keyword'] ?? ''}',
        hint: j['hint']?.toString(),
      );
}
