import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/core/scaffold/window_drag_bar.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_type_switch.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:window_manager/window_manager.dart';

/// Milliseconds from releasing the Manga tab to the type changing.
Future<int> _clickDelay(
  WidgetTester tester,
  Widget Function(Widget child) bar,
) async {
  final container = ProviderContainer();
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        home: FTheme(
          data: FThemeData(touch: false, colors: FColors.neutralDark),
          child: Material(
            child: Align(
              alignment: Alignment.topLeft,
              child: bar(
                const SizedBox(
                  height: 44,
                  child: Row(children: [HomeTypeSwitch(dense: true)]),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  container.listen(homeDashboardProvider, (_, _) {});
  await tester.tap(find.text('Manga'));
  var ms = 0;
  while (container.read(homeDashboardProvider).type != ExtensionType.manga &&
      ms < 1000) {
    await tester.pump(const Duration(milliseconds: 10));
    ms += 10;
  }
  await tester.pumpAndSettle();
  return ms;
}

void main() {
  setUpAll(I18nStatic.warmUp);

  testWidgets('top-bar controls answer a click at once', (tester) async {
    final wrapped = await _clickDelay(
      tester,
      (child) => DragToMoveArea(child: child),
    );
    final fixed = await _clickDelay(
      tester,
      (child) => WindowDragBar(child: child),
    );
    printOnFailure('DragToMoveArea $wrapped ms, WindowDragBar $fixed ms');
    debugPrint('click delay: DragToMoveArea $wrapped ms, fixed $fixed ms');
    expect(wrapped, greaterThanOrEqualTo(300), reason: 'the cause');
    expect(fixed, 0);
  }, variant: const TargetPlatformVariant({TargetPlatform.linux}));
}
