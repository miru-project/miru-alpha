// The two-stage swipe outside History: a rounded grid tile, and a
// shrink-wrapped list whose parent does the scrolling (offline episodes).
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/widget/swipe_reveal.dart';

void main() {
  testWidgets('grid tile: size kept, tap on the button acts once', (
    tester,
  ) async {
    final open = ValueNotifier<Object?>(null);
    addTearDown(open.dispose);
    var removed = 0, opened = 0;
    await tester.pumpWidget(
      _app(
        GridView.count(
          crossAxisCount: 2,
          childAspectRatio: 0.667,
          children: [
            for (var i = 0; i < 4; i++)
              SwipeReveal(
                id: i,
                openRow: open,
                icon: FLucideIcons.heartMinus,
                label: 'Remove',
                actionWidth: 72,
                borderRadius: BorderRadius.circular(8),
                onAction: () => removed++,
                child: GestureDetector(
                  onTap: () => opened++,
                  child: ColoredBox(
                    color: const Color(0xFF888888),
                    child: Text('T$i'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    final box = find.ancestor(
      of: find.text('T0'),
      matching: find.byType(ColoredBox),
    );
    expect(
      tester.getSize(box.first),
      tester.getSize(find.byType(SwipeReveal).first),
    );
    await tester.fling(find.text('T0'), const Offset(-150, 0), 2000);
    await tester.pumpAndSettle();
    expect(removed, 0);
    expect(tester.getSize(find.bySubtype<FTappable>()).width, 72);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect((removed, opened), (1, 0));
    await tester.tap(find.text('T1'));
    expect(opened, 1);
  });

  testWidgets('shrink-wrapped list: the page scrolling closes it', (
    tester,
  ) async {
    final open = ValueNotifier<Object?>(null);
    addTearDown(open.dispose);
    await tester.pumpWidget(
      _app(
        SingleChildScrollView(
          child: ListView(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (var i = 0; i < 30; i++)
                SwipeReveal(
                  id: i,
                  openRow: open,
                  icon: FLucideIcons.trash2,
                  label: 'Delete',
                  onAction: () {},
                  child: SizedBox(height: 56, child: Text('E$i')),
                ),
            ],
          ),
        ),
      ),
    );
    await tester.fling(find.text('E1'), const Offset(-200, 0), 2000);
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsOneWidget);
    await tester.drag(find.text('E5'), const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(find.text('Delete'), findsNothing);
  });
}

Widget _app(Widget child) => MaterialApp(
  home: FTheme(
    data: FThemeData(touch: true, colors: FColors.neutralLight),
    child: FScaffold(childPad: false, child: child),
  ),
);
