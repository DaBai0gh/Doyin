import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fvp/fvp.dart' as fvp;

import 'app.dart';
import 'data/local/local_store.dart';
import 'core/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 让 video_player 走 fvp（FFmpeg）后端，FLV/HLS 都能解
  fvp.registerWith();
  SystemChrome.setSystemUIOverlayStyle(AppTheme.overlay);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final bridge = await LocalStore.instance.bridgeUrl();
  runApp(DouyingApp(api: buildApi(bridgeUrl: bridge)));
}
