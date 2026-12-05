import 'package:flutter/material.dart';

/// 统一的排版尺度。所有页面只用这里的值。
/// 主网格 8pt（x2=8, x4=16, x6=24, x8=32），x1=4 只用于图标与文字的细缝。
class T {
  T._();

  // 间距（4 的倍数）
  static const double x1 = 4;   // 半格
  static const double x2 = 8;
  static const double x3 = 12;
  static const double x4 = 16;
  static const double x5 = 20;
  static const double x6 = 24;
  static const double x8 = 32;

  // 字号
  static const double fs10 = 10;
  static const double fs11 = 11;
  static const double fs12 = 12;
  static const double fs13 = 13;
  static const double fs14 = 14;
  static const double fs15 = 15;
  static const double fs17 = 17;
  static const double fs20 = 20;

  // 圆角
  static const double r6 = 6;
  static const double r10 = 10;
  static const double r14 = 14;
  static const double r18 = 18;
  static const double r26 = 26;

  // 图标
  static const double iconRail = 33; // 右侧互动栏
  static const double iconSmall = 18;
  static const double iconNav = 22;

  // 内容左边界（全局统一，保证竖屏信息对齐）
  static const double gutter = 12;
  // 右侧互动栏宽度
  static const double railWidth = 64;

  // 文字样式
  static const TextStyle title = TextStyle(
    fontSize: fs17,
    fontWeight: FontWeight.w600,
    height: 1.3,
    color: Colors.white,
  );
  static const TextStyle body = TextStyle(
    fontSize: fs14,
    height: 1.4,
    color: Colors.white,
  );
  static const TextStyle caption = TextStyle(
    fontSize: fs12,
    height: 1.3,
    color: Color(0x99FFFFFF),
  );
  static const TextStyle tiny = TextStyle(
    fontSize: fs11,
    height: 1.3,
    color: Color(0x80FFFFFF),
  );

  // 动效：HIG 要求短、可预期，统一用这两个值
  static const Duration motionFast = Duration(milliseconds: 180);
  static const Duration motionBase = Duration(milliseconds: 240);
  static const Curve motionCurve = Curves.easeOutCubic;

  /// 视频上的文字统一带阴影，压在亮画面上也读得清
  static const List<Shadow> scrim = [
    Shadow(color: Color(0x99000000), blurRadius: 6),
  ];
}
