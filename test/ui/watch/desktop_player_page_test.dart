import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/desktop_player_bars.dart';
import 'package:miru_alpha/ui/features/watch/views/watch_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/router/router_util.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

/// As the entry points build it: [savePath] is set from Downloads only.
WatchParams _param(ExtensionType type, {required String? savePath}) =>
    WatchParams(
      meta: ExtensionMeta(
        name: 'M',
        version: '1',
        author: 't',
        license: 'MIT',
        lang: 'en',
        packageName: 'p',
        webSite: '',
        tags: const [],
        api: 'v2',
        type: type,
      ),
      type: type,
      url: 'e1',
      selectedGroupIndex: 0,
      selectedEpisodeIndex: 0,
      name: 'Show',
      detailImageUrl: '',
      detailUrl: 'd',
      savePath: savePath,
      epGroup: [
        ExtensionEpisodeGroup(
          title: 'Main',
          urls: [ExtensionEpisode(name: 'Episode 1', url: 'e1')],
        ),
      ],
    );

void main() {
  setUpAll(() async {
    await I18nStatic.warmUp();
    MiruRequest.ensureInitalized(host: 'http://127.0.0.1:1');
  });

  testWidgets('slides up on push, down on pop', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Text('under')),
        GoRoute(
          path: '/video',
          pageBuilder: (_, state) => RouterUtil.slideUpPage(
            state: state,
            child: const SizedBox.expand(key: Key('video')),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    final video = find.byKey(const Key('video'));
    Offset at() => tester.getTopLeft(video);

    router.push('/video');
    await tester.pump();
    await tester.pump();
    final tops = [at().dy];
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      expect(at().dx, 0);
      tops.add(at().dy);
    }
    expect(tops.first, greaterThan(500));
    expect(tops, orderedEquals([...tops]..sort((a, b) => b.compareTo(a))));
    await tester.pumpAndSettle();
    expect(at(), Offset.zero);

    router.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 130));
    expect(at().dx, 0);
    expect(at().dy, greaterThan(0));
    await tester.pumpAndSettle();
    expect(video, findsNothing);
    expect(find.text('under'), findsOneWidget);
  });

  // the app's own route, opened as Continue watching / Downloads do
  for (final (from, type, savePath, slides) in [
    ('continue watching', ExtensionType.bangumi, null, true),
    ('downloads', ExtensionType.bangumi, '/tmp/e1.mp4', true),
    ('continue reading', ExtensionType.manga, null, false),
  ]) {
    testWidgets('$from: ${slides ? 'slides up' : 'default'}', (tester) async {
      MiruSettings.seedDefaultsForTest();
      tester.view
        ..physicalSize = const Size(1400, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const Text('under')),
          RouterUtil.appRouter.configuration.routes
              .whereType<GoRoute>()
              .firstWhere((r) => r.path == '/watch'),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            routerConfig: router,
            builder: (_, child) => FTheme(
              data: ThemeUtils.resolveDarkTheme('zinc', 'none').desktop,
              child: child!,
            ),
          ),
        ),
      );
      await tester.pump();
      router.push('/watch', extra: _param(type, savePath: savePath));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      final view = find.byType(WatchView);
      final page = ModalRoute.of(tester.element(view))!.settings;
      expect(page, slides ? isA<CustomTransitionPage>() : isA<MaterialPage>());
      if (slides) {
        final top = tester.getTopLeft(view);
        expect(top.dx, 0);
        expect(top.dy, inExclusiveRange(0, 800));
      }
      await tester.pump(const Duration(seconds: 1));
      expect(tester.getTopLeft(view), Offset.zero);

      router.pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 130));
      if (slides) expect(tester.getTopLeft(view).dy, greaterThan(0));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(view, findsNothing);
      expect(find.text('under'), findsOneWidget);
    });
  }

  testWidgets('way out is a chevron at the far right', (tester) async {
    tester.view
      ..physicalSize = const Size(1400, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var closed = 0;
    final param = _param(ExtensionType.bangumi, savePath: null);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: FTheme(
            data: ThemeUtils.resolveDarkTheme('zinc', 'none').desktop,
            child: Align(
              alignment: Alignment.topCenter,
              child: DesktopPlayerHeader(
                epProvider: episodeProvider(param),
                onClose: () => closed++,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final chevron = find.byIcon(FLucideIcons.chevronDown);
    expect(tester.getCenter(chevron).dx, greaterThan(1400 - 50));
    expect(tester.getTopLeft(find.text('Show')).dx, 20);
    await tester.tap(chevron);
    // the button's press timer
    await tester.pump(const Duration(seconds: 1));
    expect(closed, 1);
  });
}
