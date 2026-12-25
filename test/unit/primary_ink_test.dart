import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/theme/miru_colors.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

void main() {
  test('every accent reads 4.5:1 as text, light and dark', () {
    for (final base in baseColorsData.keys) {
      for (final accent in ['none', ...primaryColorsData.keys]) {
        for (final light in [true, false]) {
          final c = ThemeUtils.composeColors(base, accent, light);
          for (final surface in [c.background, c.card]) {
            expect(
              contrastRatio(c.primaryInk, surface),
              greaterThanOrEqualTo(4.5),
              reason: '$base $accent light=$light',
            );
          }
        }
      }
    }
  });

  test('an accent that already reads is left alone', () {
    final blue = ThemeUtils.composeColors('zinc', 'blue', true);
    expect(blue.primaryInk, blue.primary);
  });
}
