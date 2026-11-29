import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'core/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(AppTheme.overlay);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(DouyingApp(api: buildApi()));
}
