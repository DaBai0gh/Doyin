import 'dart:math' as math;
import 'package:flutter/widgets.dart';

/// 浮动导航与播放器共用基线，避免系统底部安全区造成遮挡。
class NavigationMetrics {
  static const gutter = 12.0;
  static double barHeight(BuildContext context) =>
      (MediaQuery.textScalerOf(context).scale(15) + 36).clamp(56.0, 88.0);
  static double safeBottom(BuildContext context) =>
      math.max(0, MediaQuery.paddingOf(context).bottom) + 10;
  static double progressBaseline(BuildContext context) =>
      barHeight(context) + safeBottom(context) + 12;
}
