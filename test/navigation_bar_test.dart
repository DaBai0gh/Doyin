import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:douying/features/shell/main_shell.dart';
import 'package:douying/widgets/refractive_glass.dart';

Widget _host(Widget bar) => MaterialApp(
      home: Scaffold(
        extendBody: true,
        body: const SizedBox.expand(
          child: ColoredBox(color: Color(0xFF2A1A12)),
        ),
        bottomNavigationBar: bar,
      ),
    );

void main() {
  testWidgets('bar renders two glass surfaces', (tester) async {
    await tester.pumpWidget(_host(
      TracesNavigationBar(index: 0, unread: 0, onTap: (_) {}),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    // 底栏一块 + 发布按钮一块
    expect(find.byType(RefractiveGlass), findsNWidgets(2));
    expect(find.text('首页'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('text navigation and publish keep separate actions',
      (tester) async {
    final selected = <int>[];
    await tester.pumpWidget(_host(
      TracesNavigationBar(index: 0, unread: 0, onTap: selected.add),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('消息'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('发布作品'));
    await tester.pump();
    expect(selected, [3, 2]);
  });

  testWidgets('long press slides across tabs and commits on release',
      (tester) async {
    int? selected;
    await tester.pumpWidget(_host(
      TracesNavigationBar(index: 0, unread: 0, onTap: (v) => selected = v),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    final gesture =
        await tester.startGesture(tester.getCenter(find.text('首页')));
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(tester.getCenter(find.text('我')));
    await tester.pump();
    expect(selected, isNull);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(selected, 4);
  });
}
