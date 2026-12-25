// Mobile context menu: placement, haptics, ways to pick and to back out.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';

const _bounds = Rect.fromLTRB(8, 40, 392, 860);
const _menu = Size(200, 160);

ContextMenuPlacement _place(Rect item, {double? x, Rect bounds = _bounds}) =>
    ContextMenuPlacement.compute(
      bounds: bounds,
      item: item,
      menu: _menu,
      anchorX: x ?? item.center.dx,
    );

void main() {
  group('placement', () {
    test('room below: item grows in place, menu under its near edge', () {
      const item = Rect.fromLTWH(40, 200, 180, 270);
      final p = _place(item, x: 60);
      expect(p.item.center, item.center);
      expect(p.item.width, closeTo(180 * 1.04, 0.01));
      expect(p.menu.top, closeTo(p.item.bottom + 10, 0.01));
      expect(p.menu.left, closeTo(p.item.left, 0.01));
    });

    test('full-width row: never grows past the screen', () {
      final p = _place(const Rect.fromLTWH(0, 200, 400, 84));
      expect(p.item.width, closeTo(_bounds.width, 0.01));
    });

    test('right half: menu lines up with the right edge', () {
      final p = _place(const Rect.fromLTWH(190, 200, 180, 270));
      expect(p.menu.right, closeTo(p.item.right, 0.01));
    });

    test('near the bottom: item stays, menu above', () {
      const item = Rect.fromLTWH(40, 700, 180, 84);
      final p = _place(item);
      expect(p.item.center, item.center);
      expect(p.menu.bottom, closeTo(p.item.top - 10, 0.01));
    });

    test('no room either side: item moves up, menu below', () {
      final p = _place(const Rect.fromLTWH(40, 150, 180, 600));
      expect(p.menu.bottom, _bounds.bottom);
      expect(p.item.bottom, closeTo(p.menu.top - 10, 0.01));
    });

    test('half under a header or off the bottom: brought fully into view', () {
      expect(_place(const Rect.fromLTWH(12, -30, 180, 84)).item.top, 40);
      final low = _place(const Rect.fromLTWH(12, 830, 180, 84));
      expect(low.item.bottom, closeTo(860, 0.01));
      expect(low.menu.bottom, lessThan(low.item.top));
    });

    test('landscape: beside the item, on the side with room', () {
      const land = Rect.fromLTRB(40, 8, 850, 380);
      final p = _place(const Rect.fromLTWH(50, 40, 180, 270), bounds: land);
      expect(p.menu.left, closeTo(p.item.right + 10, 0.01));
      final q = _place(const Rect.fromLTWH(660, 40, 180, 270), bounds: land);
      expect(q.menu.right, closeTo(q.item.left - 10, 0.01));
    });

    test('always on screen, never over the item', () {
      for (var w = 80.0; w <= 400; w += 80) {
        for (var h = 60.0; h <= 1200; h += 190) {
          for (var x = -40.0; x < 400; x += 55) {
            for (var y = -200.0; y < 900; y += 90) {
              final p = _place(Rect.fromLTWH(x, y, w, h));
              final why = '$x,$y ${w}x$h → ${p.item} ${p.menu}';
              final near = _bounds.inflate(0.01);
              for (final r in [p.item, p.menu]) {
                expect(near.expandToInclude(r), near, reason: why);
              }
              expect(
                p.item.deflate(0.01).overlaps(p.menu),
                isFalse,
                reason: why,
              );
            }
          }
        }
      }
    });
  });

  group('menu', () {
    late List<String> haptics;
    late List<String> picked;

    Future<void> pump(
      WidgetTester tester, {
      Alignment at = Alignment.center,
      double textScale = 1,
    }) async {
      haptics = [];
      picked = [];
      tester.view
        ..physicalSize = const Size(400, 900)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            haptics.add('${call.arguments}'.split('.').last);
          }
          return null;
        },
      );
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: FTheme(
              data: FThemeData(touch: true, colors: FColors.neutralLight),
              child: child!,
            ),
          ),
          home: Align(
            alignment: at,
            child: ContextMenuRegion(
              label: 'Frieren',
              actions: () => [
                for (final a in ['Resume', 'Go to detail', 'Remove'])
                  ContextMenuAction(
                    label: a,
                    icon: FLucideIcons.play,
                    destructive: a == 'Remove',
                    onPress: () => picked.add(a),
                  ),
              ],
              builder: (context, open) => FTappable(
                onPress: () => picked.add('tap'),
                onLongPress: open,
                child: const ContextMenuTarget(
                  child: SizedBox(width: 180, height: 84, child: Text('row')),
                ),
              ),
            ),
          ),
        ),
      );
    }

    double shown(WidgetTester tester) => tester
        .widget<Opacity>(
          find
              .ancestor(of: find.text('row'), matching: find.byType(Opacity))
              .first,
        )
        .opacity;

    testWidgets('long-press lifts, ticks; a tap picks after it closes', (
      tester,
    ) async {
      await pump(tester);
      await tester.longPress(find.text('row'));
      await tester.pumpAndSettle();
      expect(haptics, ['mediumImpact']);
      expect(shown(tester), 0);
      expect(find.byType(RawImage), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      for (final a in ['Resume', 'Go to detail', 'Remove']) {
        final row = find.ancestor(
          of: find.text(a),
          matching: find.byType(FTile),
        );
        expect(tester.getSize(row.first).height, greaterThanOrEqualTo(48));
      }
      await tester.tap(find.text('Go to detail'));
      expect(picked, isEmpty);
      await tester.pumpAndSettle();
      expect(picked, ['Go to detail']);
      expect(haptics, ['mediumImpact', 'selectionClick']);
      expect(shown(tester), 1);
      expect(find.byType(RawImage), findsNothing);
    });

    testWidgets('tap outside, tap the item, back: close, nothing picked', (
      tester,
    ) async {
      await pump(tester);
      Future<void> open() async {
        await tester.longPress(find.text('row'));
        await tester.pumpAndSettle();
        expect(find.text('Remove'), findsOneWidget);
      }

      await open();
      await tester.tapAt(const Offset(20, 60));
      await tester.pumpAndSettle();
      expect(find.text('Remove'), findsNothing);
      await open();
      await tester.tapAt(tester.getCenter(find.byType(RawImage)));
      await tester.pumpAndSettle();
      expect(find.text('Remove'), findsNothing);
      await open();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Remove'), findsNothing);
      expect(picked, isEmpty);
      expect(shown(tester), 1);
    });

    testWidgets('closing: no frame without the item', (tester) async {
      await pump(tester);
      await tester.longPress(find.text('row'));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(20, 60));
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final lifted = find.byType(RawImage).evaluate().isNotEmpty;
        expect(lifted || shown(tester) == 1, isTrue, reason: 'frame $i');
      }
      expect(shown(tester), 1);
    });

    testWidgets('2× text at the bottom: on screen, no overflow', (
      tester,
    ) async {
      await pump(tester, at: Alignment.bottomRight, textScale: 2);
      await tester.longPress(find.text('row'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.text('Resume')).top, greaterThan(0));
      expect(tester.getRect(find.text('Remove')).bottom, lessThan(900));
    });
  });
}
