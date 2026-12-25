import 'dart:math' as math;
import 'dart:ui';

import 'package:forui/forui.dart';

extension PrimaryInk on FColors {
  /// [primary] for text, icons and thin lines on the page. The accents are
  /// tuned as fills: on a dark page most are 2–3:1, lime and yellow 1.4:1 on a
  /// light one. Moves towards [foreground] until it reads 4.5:1; an accent
  /// that already does is unchanged.
  Color get primaryInk {
    var ink = primary;
    for (var step = 0; step < 20 && _contrast(ink) < 4.5; step++) {
      ink = Color.lerp(ink, foreground, 0.08)!;
    }
    return ink;
  }

  /// Against the harder of the two surfaces it sits on.
  double _contrast(Color ink) =>
      math.min(contrastRatio(ink, background), contrastRatio(ink, card));
}

/// WCAG contrast ratio, 1..21.
double contrastRatio(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}
