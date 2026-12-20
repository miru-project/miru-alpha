// Light tint contract: surfaces keep forui's order, text stays >= 4.5:1.
import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/theme/miru_colors.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final base in baseColorsData.keys) {
    for (final tint in [0.25, 0.5, 1.0]) {
      test('$base light tint $tint', () {
        final c = ThemeUtils.composeColors(
          base,
          'none',
          true,
          tintStrength: tint,
        );
        // muted/secondary sit below the background (darker in light mode)
        expect(
          c.muted.computeLuminance(),
          lessThan(c.background.computeLuminance()),
        );
        expect(c.secondary, c.muted);
        expect(_contrast(c.mutedForeground, c.background), greaterThan(4.5));
        expect(_contrast(c.mutedForeground, c.muted), greaterThan(4.5));
        expect(_contrast(c.destructive, c.background), greaterThan(4.5));
      });
    }
  }

  test('untinted light and dark keep the base scale', () {
    final light = ThemeUtils.composeColors(
      'zinc',
      'none',
      true,
      tintStrength: 0,
    );
    final scale = baseColorsData['zinc']!.light;
    expect(light.muted, Color(scale.muted));
    expect(light.mutedForeground, Color(scale.mutedForeground));
    final dark = ThemeUtils.composeColors('zinc', 'none', false);
    expect(dark.muted, Color(baseColorsData['zinc']!.dark.muted));
  });
}
