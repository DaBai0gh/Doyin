import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 底部所有浮层的共用几何。
///
/// 一屏视频的底部有四层，从下往上：系统安全区、玻璃底栏、进度条、文案与互动列。
/// 全部由这里算，避免各写一套数字后互相错位（上一版就是进度条压在文案下面）。
class NavigationMetrics {
  /// 底栏与屏幕左右的距离
  static const gutter = 12.0;

  /// 底栏高度：跟着系统字号长，但不超过 88
  static double barHeight(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(15) + 36).clamp(56.0, 88.0);

  /// 底栏下方的留白（安全区 + 10）
  static double safeBottom(BuildContext context) =>
      math.max(0, MediaQuery.paddingOf(context).bottom) + 10;

  /// 底栏顶边到屏幕底部的距离
  static double barTop(BuildContext context) =>
      barHeight(context) + safeBottom(context);

  /// 进度条中心线：底栏上沿再往上 10
  static double progressCenter(BuildContext context) => barTop(context) + 10;

  /// 进度条占位高度（触摸区 28）
  static const progressHitHeight = 44.0;

  /// 文案块底边：给进度条留出 28 + 8 的空隙
  static double captionBottom(BuildContext context) =>
      progressCenter(context) + progressHitHeight / 2 + 8;

  /// 右侧互动列底边：和文案块同一基线，不再各自飘
  static double railBottom(BuildContext context) => captionBottom(context) + 8;

  /// 顶部内容（标题、搜索）要避开的系统状态栏高度
  static double topInset(BuildContext context) =>
      MediaQuery.paddingOf(context).top;
}
