import 'package:flutter/material.dart';

import '../data/local/local_store.dart';

/// 界面风格：液态玻璃 / 原版抖音。
///
/// 存进 LocalStore 的 `setting_ui_style`（'glass' 或 'classic'）。
/// 全局一个开关，所有用玻璃的地方都读它：
/// - glass：底栏、发布按钮、弹层走 liquid_glass_widgets 的真玻璃；
/// - classic：同样的布局换纯色/半透明黑，没有折射和模糊。
class UiStyleController extends ChangeNotifier {
  UiStyleController({bool glass = true}) : _glass = glass;

  static const _key = 'ui_style';

  bool _glass;
  bool get glass => _glass;

  static Future<bool> load() async {
    final raw = await LocalStore.instance.getText(_key);
    return raw != 'classic';
  }

  Future<void> restore() async {
    final g = await load();
    if (g == _glass) return;
    _glass = g;
    notifyListeners();
  }

  Future<void> setGlass(bool value) async {
    if (_glass == value) return;
    _glass = value;
    notifyListeners();
    await LocalStore.instance.setText(_key, value ? 'glass' : 'classic');
  }
}

/// 往下传风格，页面不用自己 watch。
class UiStyleScope extends InheritedWidget {
  const UiStyleScope({super.key, required this.glass, required super.child});

  final bool glass;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UiStyleScope>()?.glass ?? true;

  @override
  bool updateShouldNotify(UiStyleScope oldWidget) => oldWidget.glass != glass;
}
