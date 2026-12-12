import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:douying/features/shell/traces_nav_bar.dart';

void main() {
  testWidgets('capture actual navigation on a colored test background',
      (tester) async {
    final font =
        File('/usr/share/fonts/truetype/droid/DroidSansFallbackFull.ttf');
    if (font.existsSync()) {
      final bytes = font.readAsBytesSync();
      await (FontLoader('ReviewCJK')
            ..addFont(Future.value(ByteData.sublistView(bytes))))
          .load();
    }
    await tester.runAsync(LightweightLiquidGlass.preWarm);
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: ThemeData.dark().copyWith(
              textTheme:
                  ThemeData.dark().textTheme.apply(fontFamily: 'ReviewCJK')),
          home: Scaffold(
            extendBody: true,
            body: const SizedBox.expand(
                child: DecoratedBox(
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2C679B), Color(0xFF1A1724), Color(0xFFA25844)],
            )))),
            bottomNavigationBar:
                TracesNavBar(index: 0, unread: 3, onTap: (_) {}),
          ),
        )));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(tester.takeException(), isNull);
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    if (Platform.environment['TRACES_CAPTURE_SCREENSHOT'] != '1') return;
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('/tmp/traces-current-review').create(recursive: true);
      await File('/tmp/traces-current-review/glass-navigation.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  });
}
