import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/ui/features/detail/widget/hero/detail_backdrop.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:miru_alpha/utils/theme/miru_colors.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

void main() {
  test('muted text reads 4.5:1 on any cover', () {
    for (final base in baseColorsData.keys) {
      for (final light in [true, false]) {
        final c = ThemeUtils.composeColors(base, 'none', light);
        for (final cover in const [Color(0xFFFFFFFF), Color(0xFF000000)]) {
          final behind = Color.alphaBlend(
            c.background.withValues(alpha: DetailBackdrop.veil(c.brightness)),
            cover,
          );
          expect(
            contrastRatio(c.mutedForeground, behind),
            greaterThanOrEqualTo(4.5),
            reason: '$base light=$light',
          );
        }
      }
    }
  });
}
