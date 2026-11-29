import 'dart:ui' show Brightness, Color;

import 'package:flutter/painting.dart';

/// The single home of "one source, one colour".
///
/// Every surface that tints an extension — its [TextCover] tile, the directory
/// and rail icons, and the badge drawn beside a result — resolves its colour
/// through this class, so an extension cannot be teal in one place and amber in
/// another. The seed is always the extension's **name**; that is what the tile
/// call sites use, so a badge keyed on the package name would drift.
///
/// The hash is FNV-1a rather than [String.hashCode]: `hashCode` is not stable
/// across VM runs, so colours would change every launch.
abstract final class SourceColour {
  const SourceColour._();

  /// Hues taken from the app's avatar ramp: amber, coral, teal, blue, indigo,
  /// violet.
  static const List<double> ramp = [24, 8, 174, 217, 238, 262];

  /// The identity hue of [seed], 0-360, always one of [ramp].
  static double hueOf(String seed) => ramp[_fnv(seed) % ramp.length];

  /// A flat fill + readable letter for a [TextCover] tile at the given
  /// [brightness]. Both pairs clear WCAG AA (>= 4.5:1).
  static ({Color fill, Color foreground}) tonalPair(
    Brightness brightness,
    String seed,
  ) {
    final hue = hueOf(seed);
    return switch (brightness) {
      Brightness.dark => (
        fill: HSLColor.fromAHSL(1, hue, 0.52, 0.38).toColor(),
        foreground: HSLColor.fromAHSL(1, hue, 0.65, 0.93).toColor(),
      ),
      Brightness.light => (
        fill: HSLColor.fromAHSL(1, hue, 0.72, 0.90).toColor(),
        foreground: HSLColor.fromAHSL(1, hue, 0.60, 0.28).toColor(),
      ),
    };
  }

  /// A bright accent for a source, readable as a badge label or a hairline on
  /// a dark surface.
  ///
  /// Not brightness-dependent: a badge rides arbitrary poster art, so it always
  /// takes the dark-surface ramp.
  static Color accentOf(String seed) =>
      HSLColor.fromAHSL(1, hueOf(seed), 0.62, 0.62).toColor();

  /// FNV-1a over the seed's code units, masked to 32 bits.
  static int _fnv(String seed) {
    var hash = 0x811c9dc5;
    for (final unit in seed.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xffffffff;
    }
    return hash;
  }
}
