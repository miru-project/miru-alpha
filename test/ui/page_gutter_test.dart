// Page side padding: one value; back glyphs line up whether the page pads
// itself or sits in the scaffold's padding.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/core/scaffold/snapsheet_header.dart';

void main() {
  final theme = FThemeData(touch: true, colors: FColors.neutralLight);

  test('kPageGutter is what FScaffold adds', () {
    expect(theme.scaffoldStyle.childPadding.horizontal, kPageGutter * 2);
  });

  testWidgets('SnapSheetNested.back in a padded page: glyph 4, title 52', (
    tester,
  ) async {
    var popped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: FTheme(
          data: theme,
          child: PopScope(
            onPopInvokedWithResult: (_, _) => popped = true,
            child: const FScaffold(
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  height: 56,
                  child: SnapSheetNested.back(title: 'Title'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final glyph = find.byIcon(FLucideIcons.chevronLeft);
    expect(tester.getTopLeft(glyph).dx, kPageBackGutter);
    expect(tester.getTopLeft(find.text('Title')).dx, 52);
    expect(tester.getSize(find.byType(HeaderBack)), const Size(44, 44));
    await tester.tap(glyph);
    await tester.pumpAndSettle();
    expect(popped, isTrue);
  });
}
