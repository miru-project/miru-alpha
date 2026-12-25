// Tracking page against made-up trackers: it must know none by name.
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/features/tracking/views/tracking_view.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/tracking_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

import 'tracking_fakes.dart';

Future<List<(String, Object?)>> _pump(
  WidgetTester tester,
  List<FakeTracker> trackers, {
  Size size = const Size(400, 900),
  double textScale = 1,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final pushed = <(String, Object?)>[];
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => const TrackingView()),
      for (final path in ['/search', '/search/input'])
        GoRoute(
          path: path,
          redirect: (_, state) {
            pushed.add((path, state.extra));
            return null;
          },
          builder: (_, _) => const SizedBox(),
        ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        backendConnectionProvider.overrideWith(FakeConnection.new),
        trackersProvider.overrideWithValue(trackers),
        trackingBrowserProvider.overrideWithValue((_) async => true),
      ],
      child: MaterialApp.router(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: FTheme(
            data: FThemeData(touch: true, colors: FColors.neutralLight),
            child: child!,
          ),
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return pushed;
}

/// Opens the wheel and flicks it [by] rows.
Future<void> _spin(WidgetTester tester, int by) async {
  await tester.tap(find.byIcon(FLucideIcons.chevronsUpDown));
  await tester.pumpAndSettle();
  final wheel = tester.widget<ListWheelScrollView>(
    find.byType(ListWheelScrollView),
  );
  (wheel.controller! as FixedExtentScrollController).jumpToItem(by);
  await tester.pumpAndSettle();
}

/// Taps above the sheet.
Future<void> _close(WidgetTester tester) => tester.tapAt(const Offset(200, 40));

Future<void> _switchTo(WidgetTester tester, int index) async {
  await _spin(tester, index);
  await _close(tester);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    seedTracking();
    await I18nStatic.warmUp();
  });

  testWidgets('switching shows each tracker\'s own lists', (tester) async {
    await _pump(tester, [
      countingTracker(),
      listingTracker(user: mika.copyWith(name: 'Mika 2')),
    ]);
    expect(find.text('Frieren'), findsOneWidget);
    expect(find.text('5/28', findRichText: true), findsOneWidget);

    // The sheet says who is signed in to the one on screen.
    await _spin(tester, 0);
    expect(find.text('Mika on Counts'), findsOneWidget);
    await _close(tester);
    await tester.pumpAndSettle();

    await _switchTo(tester, 1);
    await _spin(tester, 1);
    expect(find.text('Mika 2 on Lists'), findsOneWidget);
    await _close(tester);
    await tester.pumpAndSettle();
    expect(find.text('Frieren'), findsNothing);
    expect(find.text('Alien'), findsOneWidget);
    expect(find.text('8.5'), findsOneWidget);
  });

  testWidgets('tapping a row picks it and closes the sheet', (tester) async {
    await _pump(tester, [countingTracker(), listingTracker(user: mika)]);
    await _spin(tester, 0);
    await tester.tap(find.text('Lists'));
    await tester.pumpAndSettle();
    expect(find.byType(ListWheelScrollView), findsNothing);
    expect(find.text('Alien'), findsOneWidget);
  });

  testWidgets('a turned wheel applies on closing, not before', (tester) async {
    await _pump(tester, [countingTracker(), listingTracker(user: mika)]);
    await _spin(tester, 0);
    await tester.drag(
      find.byType(ListWheelScrollView),
      const Offset(0, -60),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(find.byType(ListWheelScrollView), findsOneWidget);
    expect(find.text('Frieren'), findsOneWidget);
    await _close(tester);
    await tester.pumpAndSettle();
    expect(find.text('Alien'), findsOneWidget);
  });

  testWidgets('closing an untouched wheel changes nothing', (tester) async {
    await _pump(tester, [countingTracker(), listingTracker(user: mika)]);
    await tester.enterText(find.byType(EditableText), 'frie');
    await tester.pumpAndSettle();
    await _spin(tester, 0);
    await _close(tester);
    await tester.pumpAndSettle();
    expect(find.text('Frieren'), findsOneWidget);
    expect(find.text('Mushishi'), findsNothing);
  });

  testWidgets('signed in to one tracker only: the other asks', (tester) async {
    await _pump(tester, [countingTracker(), listingTracker()]);
    await _switchTo(tester, 1);
    await tester.tap(find.text('Log in to Lists'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Waiting for Lists'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Log in to Lists'), findsOneWidget);
  });

  testWidgets('no API key: points to Settings, updates once added', (
    tester,
  ) async {
    final tracker = countingTracker(user: null)..ready = false;
    await _pump(tester, [tracker]);
    expect(find.text('Open Settings'), findsOneWidget);
    tracker.ready = true;
    MiruSettings.revision.value++;
    await tester.pumpAndSettle();
    expect(find.text('Log in to Counts'), findsOneWidget);
  });

  testWidgets('offline: retry, not a sign-in', (tester) async {
    final tracker = countingTracker()..offline = true;
    await _pump(tester, [tracker]);
    expect(find.text('Log in to Counts'), findsNothing);
    tracker.offline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Frieren'), findsOneWidget);
  });

  testWidgets('list pill and search narrow; clear restores', (tester) async {
    await _pump(tester, [countingTracker()]);
    await tester.tap(find.text('Planning').first);
    await tester.pumpAndSettle();
    expect(find.text('Frieren'), findsNothing);
    await tester.enterText(find.byType(EditableText), 'frie');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear filters'));
    await tester.pumpAndSettle();
    expect(find.text('Frieren'), findsOneWidget);
    expect(find.text('Mushishi'), findsOneWidget);
  });

  testWidgets('menu opens the editor; tap finds the title in sources', (
    tester,
  ) async {
    final tracker = countingTracker();
    final pushed = await _pump(tester, [tracker]);
    await tester.longPress(find.text('Frieren'));
    await tester.pumpAndSettle();
    expect(find.text('Open on Counts'), findsOneWidget);
    await tester.tap(find.text('Edit progress'));
    await tester.pumpAndSettle();
    expect(tracker.calls, ['edit 1']);
    await tester.tap(find.text('Frieren'));
    await tester.pumpAndSettle();
    expect(pushed.last, ('/search/input', 'Frieren'));
  });

  testWidgets('menu edits lists; a rating leaves with its score', (
    tester,
  ) async {
    seedTracking(tracker: 'lists');
    final tracker = listingTracker(user: mika);
    await _pump(tester, [countingTracker(), tracker]);
    await tester.longPress(find.text('Alien'));
    await tester.pumpAndSettle();
    expect(find.text('Edit progress'), findsNothing);
    expect(find.text('Add to Favorites'), findsOneWidget);
    expect(find.text('Remove from Rated'), findsNothing);
    await tester.tap(find.text('Remove from Watchlist'));
    await tester.pumpAndSettle();
    expect(tracker.calls.last, 'watchlist 11 false null');
    expect(find.text('Alien'), findsNothing);

    // The unscored copy on the watchlist.
    await tester.longPress(find.text('Dune').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove from Rated'));
    await tester.pumpAndSettle();
    expect(tracker.calls.last, 'rated 10 false 8.5');
  });

  testWidgets('search and filters stay while scrolling, and work there', (
    tester,
  ) async {
    await _pump(tester, [
      FakeTracker(
        't',
        name: 'Many',
        user: mika,
        content: {
          TrackingList.current: [
            for (var i = 0; i < 60; i++) entry(i, 'Title $i'),
            entry(
              98,
              'メタリックルージュ',
            ).copyWith(otherTitles: const ['Metallic Rouge']),
          ],
          TrackingList.planning: [entry(99, 'P')],
        },
      ),
    ]);
    // First cover in the top quarter of the page.
    expect(
      tester.getTopLeft(find.byType(TrackingTile).first).dy,
      lessThan(900 / 4),
    );
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -1500));
    await tester.pumpAndSettle();
    expect(find.text('Many').hitTestable(), findsNothing);
    expect(find.text('Planning').hitTestable(), findsOneWidget);

    // Still a long result: it starts at its top, not mid-list.
    await tester.enterText(find.byType(EditableText).hitTestable(), 'title');
    await tester.pumpAndSettle();
    expect(find.text('Title 0').hitTestable(), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'rouge metal');
    await tester.pumpAndSettle();
    expect(find.byType(TrackingTile), findsOneWidget);
    expect(find.text('メタリックルージュ'), findsOneWidget);
  });

  testWidgets('log out asks first', (tester) async {
    final tracker = countingTracker();
    await _pump(tester, [tracker]);
    await _spin(tester, 0);
    await tester.tap(find.byIcon(FLucideIcons.logOut));
    await tester.pumpAndSettle();
    expect(tracker.calls, isEmpty);
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(tracker.calls, ['logout']);
    expect(find.text('Log in to Counts'), findsOneWidget);
  });

  testWidgets('a dozen trackers: the wheel reaches the last', (tester) async {
    final many = [
      for (var i = 0; i < 12; i++)
        FakeTracker('t$i', name: 'Tracker $i', user: mika),
    ];
    await _pump(tester, many, size: const Size(320, 640), textScale: 2);
    expect(tester.takeException(), isNull);
    await _switchTo(tester, 11);
    expect(MiruSettings.getSetting<String>(SettingKey.trackingService), 't11');
    expect(tester.takeException(), isNull);
  });

  for (final (size, scale) in const [
    (Size(320, 640), 2.0),
    (Size(1400, 900), 1.0),
  ]) {
    testWidgets('fits $size at ${scale}x', (tester) async {
      await _pump(
        tester,
        [countingTracker(), listingTracker()],
        size: size,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await _switchTo(tester, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
