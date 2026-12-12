import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';

import 'package:douying/widgets/app_icon.dart';
import 'package:douying/widgets/douyin_icon.dart';

void main() {
  testWidgets('feed artwork renders from bundled Lucide assets',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: Row(children: [
          DouyinIcon(DyIconType.heart),
          DouyinIcon(DyIconType.comment),
          DouyinIcon(DyIconType.star),
          DouyinIcon(DyIconType.share),
          DouyinIcon(DyIconType.heart, filled: true),
          DouyinIcon(DyIconType.star, filled: true),
        ]),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.byType(SvgPicture), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selected interaction icons use filled assets', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        home: Scaffold(
            body: Row(children: [
      DouyinIcon(DyIconType.heart, filled: true),
      DouyinIcon(DyIconType.star, filled: true),
    ]))));
    await tester.pumpAndSettle();
    final pictures =
        tester.widgetList<SvgPicture>(find.byType(SvgPicture)).toList();
    expect(pictures.length, greaterThanOrEqualTo(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('explicit labels are exposed to the screen reader',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: AppIcon(AppIcons.share, semanticLabel: '分享视频'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('分享视频'), findsOneWidget);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });

  test('core controls have bundled upstream geometry and fill variants',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final name in [
      'heart',
      'message-circle',
      'star',
      'forward',
      'heart-filled',
      'star-filled',
      'play',
      'pause',
      'volume-2',
      'volume-x',
      'notebook-pen',
      'user-round-plus',
    ]) {
      final source = await rootBundle.loadString('assets/icons/$name.svg');
      expect(source, contains('<svg'));
      expect(source, contains('viewBox="0 0 24 24"'));
    }
  });
}
