import 'package:flutter/material.dart';

/// 「墨影」配色：深墨绿底 + 薄荷绿主色 + 琥珀强调。
/// 相比抖音原版的纯黑+红，这套更柔和、更耐看，夜里刷久不刺眼。
class AppColors {
  AppColors._();

  // ---------- 底色 ----------
  static const Color bg = Color(0xFF0E1311);
  static const Color surface = Color(0xFF16201C);
  static const Color surfaceHigh = Color(0xFF1F2B26);
  static const Color surfaceGlass = Color(0x14FFFFFF);
  static const Color divider = Color(0xFF27332E);

  // ---------- 品牌色 ----------
  static const Color primary = Color(0xFF3DDC97); // 薄荷绿
  static const Color accent = Color(0xFFF2C14E); // 琥珀
  static const Color info = Color(0xFF7FB3FF); // 雾蓝

  // 兼容旧命名（内部统一用 primary / accent）
  static const Color douyinRed = primary;
  static const Color douyinCyan = accent;

  static const Color like = Color(0xFFFF5A6E);
  static const Color warning = accent;

  // ---------- 文字 ----------
  static const Color textPrimary = Color(0xFFF2F5F3);
  static const Color textSecondary = Color(0xB3EAF0EC);
  static const Color textTertiary = Color(0x8CEAF0EC);

  static const List<Color> brandGradient = [primary, accent];
  static const List<Color> glassGradient = [
    Color(0x1FFFFFFF),
    Color(0x0DFFFFFF)
  ];
}
