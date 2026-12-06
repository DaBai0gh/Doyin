import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'package:douying/features/shell/main_shell.dart';

/// 底栏必须活在一个 LiquidGlassLayer 里，玻璃才有东西可采样。
Widget _host(Widget bar) => MaterialApp(
      home: LiquidGlassLayer(
        settings: glassLayerSettings,
        child: Scaffold(
          extendBody: true,
          body: const SizedBox.expand(
            child: ColoredBox(color: Color(0xFF2A1A12)),
          ),
          bottomNavigationBar: bar,
        ),
      ),
    );

void main() {
  testWidgets('bar is built from real liquid glass shapes', (tester) async {
    await tester.pumpWidget(_host(
      TracesNavigationBar(index: 0, unread: 0, onTap: (_) {}),
    ));
    await tester.pump(const Duration(milliseconds: 400));
    // 底栏一块 + 选中态一块 + 发布按钮一块
    expect(find.byType(LiquidGlass), findsNWidgets(3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('text navigation and publish keep separate actions',
      (tester) async {
    final selected = <int>[];
    await tester.pumpWidget(_host(
      TracesNavigationBar(index: 0, unread: 0, onTap: selected.add),
    ));
    await tester.pump(const Duration(milliseconds: 300));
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
    await tester.pumpWidget(_host(
      TracesNavigationBar(
        index: 0,
        unread: 0,
        onTap: (v) => selected = v,
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    final first = tester.getCenter(find.text('首页'));
    final last = tester.getCenter(find.text('我'));
    final gesture = await tester.startGesture(first);
    await tester.pump(const Duration(milliseconds: 650));
    await gesture.moveTo(last);
    await tester.pump();
    // 拖动过程中只是预览，不提交
    expect(selected, isNull);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(selected, 4);
    expect(tester.takeException(), isNull);
  });
}
