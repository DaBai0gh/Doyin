import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:douying/features/shell/main_shell.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

void main() {
  testWidgets('the floating bar is real liquid glass and keeps its shape',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        bottomNavigationBar:
            TracesNavigationBar(index: 0, unread: 0, onTap: (_) {}),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    // 四个 tab + 独立发布按钮都用同一套玻璃
    expect(find.byType(LiquidGlass), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });


  testWidgets('text navigation and publish keep separate actions',
      (tester) async {
    final selected = <int>[];
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      bottomNavigationBar:
          TracesNavigationBar(index: 0, unread: 0, onTap: selected.add),
    )));
    await tester.pumpAndSettle();
    expect(find.text('首页'), findsOneWidget);
    expect(find.text('朋友'), findsOneWidget);
    expect(find.text('消息'), findsOneWidget);
    expect(find.text('我'), findsOneWidget);
    await tester.tap(find.text('消息'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('发布作品'));
    await tester.pump();
    expect(selected, [3, 2]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('long press slides through text tabs and commits on release',
      (tester) async {
    int? selected;
    await tester.pumpWidget(MaterialApp(
        home: Scaffold(
      bottomNavigationBar:
          TracesNavigationBar(index: 0, unread: 0, onTap: (v) => selected = v),
    )));
    await tester.pumpAndSettle();
    final first = tester.getCenter(find.text('首页'));
    final last = tester.getCenter(find.text('我'));
    final gesture = await tester.startGesture(first);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(last);
    await tester.pump();
    expect(selected, isNull);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(selected, 4);
    expect(tester.takeException(), isNull);
  });
}
