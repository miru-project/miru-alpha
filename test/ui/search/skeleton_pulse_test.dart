import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';

/// Pulse ticks only while a block is mounted; reduce-motion keeps it still.
Future<void> _pump(WidgetTester t, {required bool block, bool still = false}) =>
    t.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: FTheme(
          data: FThemeData(touch: false, colors: FColors.neutralLight),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SearchSkeletonPulse(
              child: Center(
                child: SizedBox(
                  width: 100,
                  child: block
                      ? const SearchSkeletonBlock(height: 12)
                      : const SizedBox(height: 12),
                ),
              ),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('idle without blocks', (t) async {
    await _pump(t, block: false);
    await t.pump();
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('ticks with a block, stops when it unmounts', (t) async {
    await _pump(t, block: true);
    await t.pump(const Duration(milliseconds: 16));
    expect(t.binding.hasScheduledFrame, isTrue);
    expect(t.getSize(find.byType(SearchSkeletonBlock)), const Size(100, 12));
    await _pump(t, block: false);
    await t.pump();
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('reduce-motion: block shown, no ticking', (t) async {
    await _pump(t, block: true, still: true);
    await t.pump();
    expect(find.byType(SearchSkeletonBlock), findsOneWidget);
    expect(t.binding.hasScheduledFrame, isFalse);
  });
}
