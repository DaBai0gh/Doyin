import 'package:flutter/material.dart';

/// 抖音原版配色：纯黑底 + 红青双色
class AppColors {
  AppColors._();

  static const Color bg = Color(0xFF000000);
  static const Color surface = Color(0xFF161823);
  static const Color surfaceHigh = Color(0xFF26293A);
  static const Color surfaceGlass = Color(0x14FFFFFF);
  static const Color divider = Color(0xFF2A2C3A);

  static const Color primary = Color(0xFFFE2C55);
  static const Color accent = Color(0xFF25F4EE);
  static const Color info = Color(0xFF25F4EE);

  static const Color douyinRed = primary;
  static const Color douyinCyan = accent;

  static const Color like = Color(0xFFFE2C55);
  static const Color warning = Color(0xFFFFB020);

  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xB3FFFFFF);
  // 60% 白：对纯黑 7.4:1，超过 HIG 的 4.5:1 下限
  static const Color textTertiary = Color(0x99FFFFFF);

  static const List<Color> brandGradient = [douyinCyan, douyinRed];
  static const List<Color> glassGradient = [
    Color(0x1FFFFFFF),
    Color(0x0DFFFFFF)
  ];
}
