// Single-source tile: title and update text, whatever the source sent.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/search/widget/search_tile.dart';

void main() {
  Future<void> pump(WidgetTester tester, String update, double scale) =>
      tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: FTheme(
              data: FThemeData(touch: true, colors: FColors.neutralDark),
              child: Center(
                child: SizedBox(
                  width: 145,
                  height: 223,
                  child: SearchTile(
                    title: "Frieren: Beyond Journey's End Season 2",
                    cover: '',
                    update: update,
                    onTap: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  testWidgets('shows the update; leaves nothing behind without one', (
    tester,
  ) async {
    await pump(tester, 'Episode 12', 1);
    expect(find.text('Episode 12'), findsOneWidget);
    await pump(tester, '', 1);
    expect(find.byType(Text), findsOneWidget);
  });

  testWidgets('long update, 2× text: no overflow', (tester) async {
    await pump(tester, 'Vol. 12 Chapter 128: The Hero of the Village', 2);
    expect(tester.takeException(), isNull);
  });
}
