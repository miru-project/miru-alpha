// Bottom sheet frame: its surface runs under the gesture bar, its content
// stays above it.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';

void main() {
  testWidgets('no gap under the sheet', (tester) async {
    tester.view
      ..physicalSize = const Size(400, 900)
      ..devicePixelRatio = 1
      ..padding = const FakeViewPadding(bottom: 24)
      ..viewPadding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: FTheme(
          data: FThemeData(touch: true, colors: FColors.neutralLight),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: HubSheetScaffold(
              title: 'Tags',
              subtitle: null,
              onClose: () {},
              footer: const SizedBox(height: 40, child: Text('Save')),
              child: const SizedBox(height: 80),
            ),
          ),
        ),
      ),
    );
    final surface = find
        .descendant(
          of: find.byType(HubSheetScaffold),
          matching: find.byType(Material),
        )
        .first;
    expect(tester.getRect(surface).bottom, 900);
    expect(tester.getRect(find.text('Save')).bottom, lessThan(900 - 24));
  });
}
