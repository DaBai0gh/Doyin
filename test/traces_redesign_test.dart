import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:douying/core/theme/navigation_metrics.dart';
import 'package:douying/data/api/douyin_raw.dart';
import 'package:douying/features/feed/video_actions.dart';
import 'package:douying/data/models/user.dart';
import 'package:douying/data/models/video.dart';
import 'package:douying/state/video_pool.dart';
import 'package:douying/widgets/login_pages.dart';

void main() {
  test('raw music metadata survives interaction updates', () {
    final video = Raw.video({
      'aweme_id': 'fixture-video',
      'author': {'nickname': 'fixture-author'},
      'music': {
        'id_str': 'fixture-music',
        'title': 'fixture-track',
        'author': 'fixture-musician',
        'play_url': {
          'url_list': ['https://example.test/audio.mp3']
        }
      },
    });
    final updated = video.copyWith(isLiked: true, diggCount: 1);
    expect(updated.musicId, 'fixture-music');
    expect(updated.musicUrl, 'https://example.test/audio.mp3');
    expect(updated.musicAuthor, 'fixture-musician');
    expect(updated.playUrl, video.playUrl);
  });

  testWidgets('navigation and progress share safe-area geometry',
      (tester) async {
    late double height, safe, progress, caption, rail;
    await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
      data: const MediaQueryData(
          padding: EdgeInsets.only(bottom: 24),
          viewPadding: EdgeInsets.only(bottom: 24),
          textScaler: TextScaler.linear(2)),
      child: Builder(builder: (context) {
        height = NavigationMetrics.barHeight(context);
        safe = NavigationMetrics.safeBottom(context);
        progress = NavigationMetrics.progressCenter(context);
        caption = NavigationMetrics.captionBottom(context);
        rail = NavigationMetrics.railBottom(context);
        return const SizedBox();
      }),
    )));
    // 2 倍字号：(15*2+34).clamp(54,84) = 64
    expect(height, 64);
    expect(safe, 32);
    // 进度线贴着底栏上沿 8，文案在其上方，互动列与文案同基线
    expect(progress, height + safe + 8);
    expect(caption, greaterThan(progress));
    expect(rail, caption);
  });

  for (final page in [
    const MeLoginPage(),
    const MessagesLoginPage(),
    const FriendsLoginPage()
  ]) {
    testWidgets('${page.runtimeType} supports compact width and enlarged type',
        (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
        data: const MediaQueryData(
            size: Size(320, 640), textScaler: TextScaler.linear(2)),
        child: page,
      )));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('long-press menu applies the selected playback speed',
      (tester) async {
    final settings = PlaySettings();
    addTearDown(settings.dispose);
    final video = VideoItem(
        id: 'fixture',
        desc: 'fixture',
        playUrl: '',
        cover: '',
        author: const User(uid: 'fixture', nickname: 'fixture', avatar: ''));
    await tester.pumpWidget(ChangeNotifierProvider.value(
      value: settings,
      child: MaterialApp(
          home: Scaffold(
              body: Builder(
                  builder: (context) => TextButton(
                      onPressed: () => showVideoMenu(context, video),
                      child: const Text('menu'))))),
    ));
    await tester.tap(find.text('menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('1.5×'));
    await tester.pumpAndSettle();
    expect(settings.speed, 1.5);
    expect(tester.takeException(), isNull);
  });
}
