import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'app.dart';
import 'data/api/cookie_provider.dart';
import 'data/local/local_store.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LightweightLiquidGlass.preWarm();
  SystemChrome.setSystemUIOverlayStyle(AppTheme.overlay);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  // 先把上次的 cookie 捞出来，首屏不用干等 WebView
  await CookieProvider.instance.loadCached();
  final bridge = await LocalStore.instance.bridgeUrl();
  runApp(DouyingApp(api: buildApi(bridgeUrl: bridge)));
}
