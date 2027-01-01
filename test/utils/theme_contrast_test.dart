// Light contract at any tint: fills and lines show on the page, cards lift off
// it, text stays >= 4.5:1, also on a fill.
import 'dart:math' as math;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/domain/models/extension.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_store_card.dart';
import 'package:miru_alpha/utils/theme/miru_colors.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final base in baseColorsData.keys) {
    for (final tint in [0.0, 0.25, 0.5, 1.0]) {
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
        expect(_contrast(c.destructive, c.muted), greaterThan(4.5));
        expect(_contrast(c.error, c.muted), greaterThan(4.5));
        expect(_contrast(c.muted, c.background), greaterThan(1.2));
        expect(_contrast(c.border, c.background), greaterThan(1.38));
        if (tint > 0) {
          expect(
            c.card.computeLuminance(),
            greaterThan(c.background.computeLuminance()),
          );
        }
      });
    }
  }

  test('dark keeps the base fills; its lines show on the page', () {
    for (final MapEntry(key: base, value: scale) in baseColorsData.entries) {
      final c = ThemeUtils.composeColors(base, 'none', false);
      expect(c.muted, Color(scale.dark.muted));
      final line = Color.alphaBlend(c.border, c.background);
      expect(_contrast(line, c.background), greaterThan(1.38), reason: base);
    }
  });

  test('media type badges read 4.5:1 on the card', () {
    for (final base in baseColorsData.keys) {
      for (final light in [true, false]) {
        final c = ThemeUtils.composeColors(base, 'none', light);
        for (final type in ExtensionType.values) {
          final ink = extensionTypeAccent(type, c.brightness);
          if (ink == null) continue;
          expect(
            math.min(_contrast(ink, c.card), _contrast(ink, c.background)),
            greaterThan(4.5),
            reason: '$base $type light=$light',
          );
        }
      }
    }
  });
}
