import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:douying/features/shell/traces_nav_bar.dart';

Widget _host(Widget bar) => MaterialApp(
      home: Scaffold(
        body:
            const SizedBox.expand(child: ColoredBox(color: Color(0xFF101014))),
        bottomNavigationBar: bar,
      ),
    );

void main() {
  testWidgets('draws four text tabs and a publish button', (tester) async {
    await tester.pumpWidget(
      _host(TracesNavBar(index: 0, unread: 0, onTap: (_) {})),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('首页'), findsOneWidget);
    expect(find.text('朋友'), findsOneWidget);
    expect(find.text('消息'), findsOneWidget);
    expect(find.text('我'), findsOneWidget);
    expect(find.bySemanticsLabel('发布作品'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping a tab reports its slot', (tester) async {
    final selected = <int>[];
    await tester.pumpWidget(
      _host(TracesNavBar(index: 0, unread: 0, onTap: selected.add)),
    );
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('消息'));
    await tester.pump();
    expect(selected, [3]);

    await tester.tap(find.bySemanticsLabel('发布作品'));
    await tester.pump();
    expect(selected, [3, 2]);
  });

  testWidgets('unread shows as a dot on the message tab', (tester) async {
    await tester.pumpWidget(
      _host(TracesNavBar(index: 0, unread: 7, onTap: (_) {})),
    );
    await tester.pump(const Duration(milliseconds: 200));
    // 新版底栏是文字 tab，未读用小红点而不是数字
    expect(find.bySemanticsLabel(RegExp(r'7\s*条未读消息')), findsOneWidget);
  });
}
