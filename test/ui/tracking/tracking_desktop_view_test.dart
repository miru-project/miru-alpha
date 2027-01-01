// Desktop Tracking against made-up trackers: same lists, filters and actions
// as the phone, through a mouse.
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/backend_connection_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/number_stepper.dart';
import 'package:miru_alpha/ui/features/tracking/views/tracking_desktop_view.dart';
import 'package:miru_alpha/ui/features/tracking/views/tracking_view.dart';
import 'package:miru_alpha/ui/features/tracking/widgets/desktop_tracking_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

import 'tracking_fakes.dart';

/// Right-click menus are forui's desktop behaviour only.
final _linux = TargetPlatformVariant.only(TargetPlatform.linux);

Future<List<(String, Object?)>> _pump(
  WidgetTester tester,
  List<FakeTracker> trackers, {
  Size size = const Size(1400, 900),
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
      GoRoute(
        path: '/search',
        redirect: (_, state) {
          pushed.add(('/search', state.extra));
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
            data: FThemeData(touch: false, colors: FColors.neutralLight),
            child: child!,
          ),
        ),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
  expect(find.byType(TrackingDesktopView), findsOneWidget);
  return pushed;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _rightClick(WidgetTester tester, Finder finder) async {
  await tester.tap(
    finder,
    buttons: kSecondaryButton,
    kind: PointerDeviceKind.mouse,
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() async {
    seedTracking();
    await I18nStatic.warmUp();
  });

  testWidgets('the menu switches trackers and remembers the pick', (
    tester,
  ) async {
    await _pump(tester, [countingTracker(), listingTracker(user: mika)]);
    expect(find.text('5 / 28'), findsOneWidget);
    expect(find.text('2 titles'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'frie');
    await tester.pumpAndSettle();

    await _tap(tester, find.text('Counts'));
    expect(find.text('Mika on Counts'), findsOneWidget);
    await _tap(tester, find.text('Lists'));
    expect(find.text('Frieren'), findsNothing);
    // The other tracker's search is gone; Dune is on two lists, counted once.
    expect(find.text('Alien'), findsOneWidget);
    expect(find.text('2 titles'), findsOneWidget);
    expect(find.text('8.5'), findsOneWidget);
    expect(
      MiruSettings.getSetting<String>(SettingKey.trackingService),
      'lists',
    );
  });

  testWidgets('list and search narrow; clear restores both', (tester) async {
    await _pump(tester, [countingTracker()]);
    await _tap(tester, find.text('Planning · 1'));
    expect(find.text('Frieren'), findsNothing);
    await tester.enterText(find.byType(EditableText), 'frie');
    await tester.pumpAndSettle();
    await _tap(tester, find.text('Clear filters'));
    expect(find.text('Frieren'), findsOneWidget);
    expect(find.text('Mushishi'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      isEmpty,
    );
  });

  testWidgets('press finds the title; right-click opens the editor', (
    tester,
  ) async {
    final tracker = countingTracker();
    final pushed = await _pump(tester, [tracker]);
    await _rightClick(tester, find.text('Frieren'));
    expect(find.text('Open on Counts'), findsOneWidget);
    await _tap(tester, find.text('Edit progress'));
    expect(tracker.calls, ['edit 1']);
    await _tap(tester, find.text('Frieren'));
    expect(pushed.last, ('/search', 'Frieren'));
  }, variant: _linux);

  testWidgets('the menu takes a title off a list', (tester) async {
    seedTracking(tracker: 'lists');
    final tracker = listingTracker(user: mika);
    await _pump(tester, [tracker]);
    await _rightClick(tester, find.text('Alien'));
    expect(find.text('Edit progress'), findsNothing);
    await _tap(tester, find.text('Remove from Watchlist'));
    expect(tracker.calls.last, 'watchlist 11 false null');
    expect(find.text('Alien'), findsNothing);
  }, variant: _linux);

  testWidgets('filters stay while scrolling; a new result starts at its top', (
    tester,
  ) async {
    await _pump(tester, [
      FakeTracker(
        't',
        name: 'Many',
        user: mika,
        content: {
          TrackingList.current: [
            for (var i = 0; i < 90; i++) entry(i, 'Title $i'),
          ],
          TrackingList.planning: [entry(99, 'P')],
        },
      ),
    ]);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.text('Many').hitTestable(), findsNothing);
    expect(find.text('Planning · 1').hitTestable(), findsOneWidget);

    await tester.enterText(find.byType(EditableText), 'title');
    await tester.pumpAndSettle();
    expect(find.text('Title 0').hitTestable(), findsOneWidget);
    expect(find.text('Many').hitTestable(), findsNothing);
  });

  testWidgets('signed out: login, wait, cancel', (tester) async {
    await _pump(tester, [countingTracker(user: null)]);
    expect(find.byType(EditableText), findsNothing);
    await tester.tap(find.text('Log in to Counts'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Waiting for Counts'), findsOneWidget);
    await _tap(tester, find.text('Cancel'));
    expect(find.text('Log in to Counts'), findsOneWidget);
  });

  testWidgets('log out asks first', (tester) async {
    final tracker = countingTracker();
    await _pump(tester, [tracker]);
    for (final answer in ['Cancel', 'Log out']) {
      await _tap(tester, find.text('Counts'));
      await _tap(tester, find.text('Log out'));
      expect(tracker.calls, isEmpty);
      await _tap(tester, find.text(answer));
    }
    expect(tracker.calls, ['logout']);
    expect(find.text('Log in to Counts'), findsOneWidget);
  });

  testWidgets('narrow window, large text, every list: fits', (tester) async {
    await _pump(
      tester,
      [
        FakeTracker(
          't',
          name: 'A tracker with quite a long name',
          user: mika,
          content: {
            for (final list in TrackingList.values)
              list: [
                entry(
                  list.index,
                  'A title long enough to need more than its two lines here',
                  progress: 12,
                  total: 24,
                  score: 10,
                ),
              ],
          },
        ),
      ],
      size: const Size(1030, 700),
      textScale: 1.5,
    );
    expect(find.byType(DesktopTrackingTile), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('number field: decimals, limits, emptied', (tester) async {
    var value = 9.5;
    await tester.pumpWidget(
      MaterialApp(
        home: FTheme(
          data: FThemeData(touch: false, colors: FColors.neutralLight),
          child: Center(
            child: SizedBox(
              width: 220,
              child: StatefulBuilder(
                builder: (_, setState) => NumberStepper(
                  label: 'Score',
                  value: value,
                  max: 10,
                  step: .5,
                  decimals: true,
                  onChanged: (v) => setState(() => value = v),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await _tap(tester, find.byIcon(FLucideIcons.plus));
    await _tap(tester, find.byIcon(FLucideIcons.plus));
    expect(value, 10);
    final field = find.byType(EditableText);
    await tester.enterText(field, '8.');
    await tester.pump();
    expect(find.text('8.'), findsOneWidget);
    await tester.enterText(field, '8.5');
    expect(value, 8.5);
    await tester.enterText(field, '11');
    expect(value, 8.5);
    await tester.enterText(field, '');
    await tester.pump();
    expect(value, 0);
    await _tap(tester, find.byIcon(FLucideIcons.minus));
    expect(value, 0);
  });
}
