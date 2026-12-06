import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app_colors.dart';
import '../../widgets/app_icon.dart';

/// iOS 式横向推入 + 淡入。自己实现而不依赖 SDK 里的
/// CupertinoPageTransitionsBuilder：它在不同 Flutter 版本里归属的库不一样。
class _SlideFadeTransitionsBuilder extends PageTransitionsBuilder {
  const _SlideFadeTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    const curve = Curves.easeOutCubic;
    final slide = Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: curve));
    final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    final pushBack = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-0.28, 0),
    ).animate(CurvedAnimation(parent: secondaryAnimation, curve: curve));
    return SlideTransition(
      position: pushBack,
      child: SlideTransition(
        position: slide,
        child: FadeTransition(opacity: fade, child: child),
      ),
    );
  }
}

/// 一套主题用到的全部颜色。浅色和深色都从这里取，
/// 免得两个主题各写一份、慢慢走偏。
class _Palette {
  const _Palette({
    required this.brightness,
    required this.bg,
    required this.surface,
    required this.surfaceHigh,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.divider,
    required this.fill,
    required this.fillStrong,
    required this.sheet,
    required this.dialog,
    required this.primary,
    required this.onPrimary,
    required this.overlay,
    required this.border,
  });

  final Brightness brightness;
  final Color bg;
  final Color surface;
  final Color surfaceHigh;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color divider;
  final Color fill;
  final Color fillStrong;
  final Color sheet;
  final Color dialog;
  final Color primary;
  final Color onPrimary;
  final SystemUiOverlayStyle overlay;
  final Color border;

  bool get isDark => brightness == Brightness.dark;
}

class AppTheme {
  AppTheme._();

  static const SystemUiOverlayStyle overlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: AppColors.bg,
    systemNavigationBarIconBrightness: Brightness.light,
  );

  static const SystemUiOverlayStyle lightOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFFFFFFFF),
    systemNavigationBarIconBrightness: Brightness.dark,
  );

  /// 统一圆角
  static const double radius = 16;

  // ---------------- 深色 ----------------
  static const _dark = _Palette(
    brightness: Brightness.dark,
    bg: AppColors.bg, // #000000
    surface: AppColors.surface, // #161823
    surfaceHigh: AppColors.surfaceHigh, // #26293A
    textPrimary: Color(0xFFFFFFFF),
    textSecondary: Color(0xB3FFFFFF),
    textTertiary: Color(0x99FFFFFF),
    divider: Color(0x1AFFFFFF),
    fill: Color(0x14FFFFFF),
    fillStrong: Color(0x24FFFFFF),
    sheet: Color(0xFF141416),
    dialog: Color(0xFF17171A),
    primary: AppColors.primary,
    onPrimary: Colors.white,
    overlay: overlay,
    border: Color(0x14FFFFFF),
  );

  // ---------------- 浅色 ----------------
  //
  // 对比度（WCAG，按 sRGB 相对亮度算）：
  //   #111114 on #FFFFFF = 18.8:1
  //   #111114 on #F4F4F6 = 17.2:1
  //   #5A5A63 on #FFFFFF =  6.8:1
  //   #5A5A63 on #F4F4F6 =  6.2:1
  //   #6B6B75 on #FFFFFF =  5.3:1（三级文字，仍过 4.5:1）
  //   白字 on #E01F45（浅色主按钮）= 4.7:1
  //   白字 on #FE2C55（抖音红）= 3.7:1，所以浅色下按钮换成更深的红
  static const _light = _Palette(
    brightness: Brightness.light,
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFF4F4F6),
    surfaceHigh: Color(0xFFEDEDF0),
    textPrimary: Color(0xFF111114),
    textSecondary: Color(0xFF5A5A63),
    textTertiary: Color(0xFF6B6B75),
    divider: Color(0xFFE6E6EA),
    fill: Color(0xFFF0F0F3),
    fillStrong: Color(0xFFE6E6EA),
    sheet: Color(0xFFFFFFFF),
    dialog: Color(0xFFFFFFFF),
    primary: Color(0xFFE01F45),
    onPrimary: Colors.white,
    overlay: lightOverlay,
    border: Color(0xFFE6E6EA),
  );

  static ThemeData get dark => _build(_dark);

  static ThemeData get light => _build(_light);

  static ThemeData _build(_Palette p) {
    final scheme = ColorScheme.fromSeed(
      seedColor: p.primary,
      brightness: p.brightness,
    ).copyWith(
      primary: p.primary,
      secondary: AppColors.accent,
      tertiary: AppColors.info,
      surface: p.surface,
      onSurface: p.textPrimary,
      error: AppColors.like,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      canvasColor: p.bg,
      splashFactory: NoSplash.splashFactory,
      highlightColor: p.fill,
      actionIconTheme: ActionIconThemeData(
        backButtonIconBuilder: (_) =>
            const AppIcon(AppIcons.arrow_back_ios_new),
        closeButtonIconBuilder: (_) => const AppIcon(AppIcons.close),
        drawerButtonIconBuilder: (_) => const AppIcon(AppIcons.menu),
        endDrawerButtonIconBuilder: (_) => const AppIcon(AppIcons.menu),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SlideFadeTransitionsBuilder(),
          TargetPlatform.iOS: _SlideFadeTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        systemOverlayStyle: p.overlay,
        iconTheme: IconThemeData(color: p.textPrimary),
        titleTextStyle: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -.1,
          color: p.textPrimary,
        ),
      ),
      textTheme: TextTheme(
        titleLarge: TextStyle(
          color: p.textPrimary,
          fontSize: 22,
          fontWeight: FontWeight.w700,
          letterSpacing: -.2,
        ),
        titleMedium: TextStyle(
          color: p.textPrimary,
          fontSize: 17,
          fontWeight: FontWeight.w600,
          letterSpacing: -.1,
        ),
        bodyMedium: TextStyle(color: p.textPrimary, fontSize: 15, height: 1.45),
        bodySmall: TextStyle(color: p.textSecondary, fontSize: 13, height: 1.4),
        labelSmall: TextStyle(color: p.textTertiary, fontSize: 11),
      ),
      dividerTheme: DividerThemeData(color: p.divider, thickness: .6),
      cardTheme: CardThemeData(
        color: p.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.dialog,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: p.border),
        ),
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: p.textPrimary,
        ),
        contentTextStyle: TextStyle(fontSize: 15, color: p.textSecondary),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: p.dialog,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: p.border),
        ),
        textStyle: TextStyle(fontSize: 15, color: p.textPrimary),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.sheet,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: p.sheet,
        showDragHandle: true,
        dragHandleColor: p.isDark ? const Color(0x40FFFFFF) : p.divider,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            p.isDark ? const Color(0xFF232326) : const Color(0xFF1B1B1E),
        elevation: 0,
        contentTextStyle: const TextStyle(fontSize: 14, color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.primary,
          foregroundColor: p.onPrimary,
          minimumSize: const Size(0, 48),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.textPrimary,
          minimumSize: const Size(0, 44),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.textPrimary,
          minimumSize: const Size(0, 48),
          side:
              BorderSide(color: p.isDark ? const Color(0x29FFFFFF) : p.divider),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: p.textPrimary,
        unselectedLabelColor: p.textSecondary,
        indicatorSize: TabBarIndicatorSize.label,
        indicator: BoxDecoration(
          color: p.fillStrong,
          borderRadius: BorderRadius.circular(999),
        ),
        dividerColor: Colors.transparent,
        labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        unselectedLabelStyle: const TextStyle(fontSize: 15),
        overlayColor: WidgetStatePropertyAll(p.fill),
        splashFactory: NoSplash.splashFactory,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: p.fill,
        selectedColor: p.fillStrong,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
        labelStyle: TextStyle(fontSize: 13, color: p.textPrimary),
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.fill,
        hintStyle: TextStyle(color: p.textTertiary, fontSize: 14),
        labelStyle: TextStyle(color: p.textSecondary, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(999),
          borderSide: BorderSide(color: p.textPrimary.withOpacity(.35)),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.textPrimary,
        linearTrackColor: p.fillStrong,
        circularTrackColor: p.fillStrong,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? Colors.white
              : (p.isDark ? Colors.white70 : Colors.white),
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? AppColors.douyinRed
              : (p.isDark ? Colors.white24 : const Color(0xFFC9C9D0)),
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        minVerticalPadding: 12,
        iconColor: p.textSecondary,
        textColor: p.textPrimary,
        subtitleTextStyle: TextStyle(fontSize: 11.5, color: p.textTertiary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      iconTheme: IconThemeData(color: p.textSecondary),
    );
  }
}

/// 通用玻璃卡片
class GlassCard extends StatelessWidget {
  const GlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(12),
    this.radius = 16,
    this.blur = 0,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final double blur;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: dark ? AppColors.surfaceGlass : const Color(0xFFFFFFFF),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color:
              dark ? Colors.white.withOpacity(0.08) : const Color(0xFFE6E6EA),
          width: 0.8,
        ),
      ),
      child: child,
    );
  }
}
