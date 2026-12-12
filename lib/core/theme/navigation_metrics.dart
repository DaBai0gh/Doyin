import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// 底部浮层的共用几何，全部从底栏顶边往上算，避免各写一套数字后错位。
///
/// 抖音的纵向顺序（从下往上）：底栏 → 细进度线 → 文案 → 互动列。
/// 文案离进度线只有十几像素，中间不空一大块。
class NavigationMetrics {
  /// 底栏与屏幕左右的距离
  static const gutter = 12.0;

  /// 底栏高度：跟系统字号长，但不超过 84
  static double barHeight(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(15) + 34).clamp(54.0, 84.0);

  /// 底栏下方留白（安全区 + 8，和 TracesNavBar 的 padding 一致）
  static double safeBottom(BuildContext context) =>
      math.max(0, MediaQuery.paddingOf(context).bottom) + 8;

  /// 底栏顶边到屏幕底部的距离
  static double barTop(BuildContext context) =>
      barHeight(context) + safeBottom(context);

  /// 进度条触摸区高度
  static const progressHitHeight = 44.0;

  /// 进度条中心线：贴着底栏上沿 8px
  static double progressCenter(BuildContext context) => barTop(context) + 8;

  /// 文案块底边：进度条上方 12px，不飘
  static double captionBottom(BuildContext context) =>
      progressCenter(context) + progressHitHeight / 2 + 12;

  /// 右侧互动列底边：和文案同一基线（音碟落在文案行里）
  static double railBottom(BuildContext context) => captionBottom(context);

  /// 顶部内容要避开的系统状态栏高度
  static double topInset(BuildContext context) =>
      MediaQuery.paddingOf(context).top;
}
