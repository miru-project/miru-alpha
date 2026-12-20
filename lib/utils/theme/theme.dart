import 'dart:math' as math;
import 'package:flutter/services.dart';

import 'package:miru_alpha/utils/theme/download_colors.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/theme/miru_colors.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';

import 'dart:ui';

/// Ordered list of selectable base (greyscale) colors, matching forui_cli's
/// [BaseColor] values.
const List<String> baseColorNames = [
  'neutral',
  'stone',
  'zinc',
  'mauve',
  'olive',
  'mist',
  'taupe',
];

/// Ordered list of selectable primary (accent) colors, matching forui_cli's
/// [PrimaryColor] values. `'none'` inherits the base color's own primary
/// (forui_cli encodes this as `'a'` / `PrimaryColor?` null).
const List<String> primaryColorNames = [
  'none',
  'amber',
  'blue',
  'cyan',
  'emerald',
  'fuchsia',
  'green',
  'indigo',
  'lime',
  'orange',
  'pink',
  'purple',
  'red',
  'rose',
  'sky',
  'teal',
  'violet',
  'yellow',
];

class ThemeUtils {
  /// Clamps [t] to the valid tint-strength range `[0, 1]`.
  static double clampTintStrength(double t) => t.clamp(0.0, 1.0);

  /// Blends [from] a [t] fraction (0..1) towards [to] in sRGB.
  static double _contrast(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  /// Darkens [fg] toward black in 5 % steps until it reaches [min]:1 on
  /// [bg] (WCAG text floor).
  static Color _ensureContrast(Color fg, Color bg, [double min = 4.5]) {
    var c = fg;
    for (var i = 0; i < 20 && _contrast(c, bg) < min; i++) {
      c = Color.lerp(c, const Color(0xFF000000), 0.05)!;
    }
    return c;
  }

  static int _blend(int from, int to, double t) {
    final a =
        (((from >> 24) & 0xFF) +
                (((to >> 24 & 0xFF) - (from >> 24 & 0xFF)) * t))
            .round();
    final r =
        (((from >> 16) & 0xFF) +
                (((to >> 16 & 0xFF) - (from >> 16 & 0xFF)) * t))
            .round();
    final g =
        (((from >> 8) & 0xFF) + (((to >> 8 & 0xFF) - (from >> 8 & 0xFF)) * t))
            .round();
    final b = ((from & 0xFF) + (((to & 0xFF) - (from & 0xFF)) * t)).round();
    return (a << 24) | (r << 16) | (g << 8) | b;
  }

  /// Composes an [FColors] from a [baseColorsData] scale and a
  /// [primaryColorsData] accent pair, applying forui_cli's exact rule:
  ///
  /// ```dart
  /// primary          = primary?.primary          ?? base.primary;
  /// primaryForeground = primary?.primaryForeground ?? base.primaryForeground;
  /// // all other 12 fields are taken from the base scale
  /// ```
  ///
  /// [primary] may be `'none'`, in which case the base's own primary pair is
  /// used. This mirrors forui_cli's 2-dimensional `base` + `primary` theme
  /// model instead of a flat list of presets.
  ///
  /// In addition, when [tintStrength] > 0, `background` and `card` are subtly
  /// tinted towards the base's `border` hue (which carries the strongest
  /// neutral tint) so that each of the 7 bases is visibly distinguishable even
  /// in light mode, restoring the perceptible surface difference of the old
  /// `FTheme.<color>` presets. The strength is user-adjustable (see
  /// [ApplicationController.changeTintStrength]); `0` means 100% faithful to
  /// forui_cli (pure white light surfaces).
  static FColors composeColors(
    String base,
    String primary,
    bool light, {
    double tintStrength = 0.5,
  }) {
    final baseScale = (baseColorsData[base] ?? baseColorsData['zinc'])!;
    final baseColors_ = light ? baseScale.light : baseScale.dark;

    final usesBasePrimary =
        primary == 'none' || !primaryColorsData.containsKey(primary);
    final primaryColors_ = !usesBasePrimary
        ? (light
              ? primaryColorsData[primary]!.light
              : primaryColorsData[primary]!.dark)
        : null;

    // Tint neutral surfaces towards the base hue so bases are distinguishable.
    // Only applied in light mode: there forui makes `background`/`card` pure
    // white for every base, so without this the base picker is invisible on
    // those surfaces. In dark mode each base already has a distinct (opaque)
    // background, and the dark `border` is semi-transparent white, so tinting
    // there would wash the surface out — we leave dark surfaces untouched.
    // `border` carries the strongest neutral tint of the light base scale.
    final t = clampTintStrength(tintStrength);
    final applyTint = light && t > 0;
    final tintedBackground = applyTint
        ? _blend(baseColors_.background, baseColors_.border, t)
        : baseColors_.background;
    final tintedCard = applyTint
        ? _blend(baseColors_.card, baseColors_.border, t)
        : baseColors_.card;

    // The tint darkens background/card but not muted/secondary, which
    // inverted forui's surface order (tabs indicator, skeletons, progress
    // track ~1.0:1) and dropped mutedForeground / destructive under 4.5:1.
    // Keep the raised surfaces below the tinted background and lift the two
    // text colours back over the floor on the darkest surface they sit on.
    final surface = applyTint
        ? Color.lerp(
            Color(tintedBackground),
            Color(baseColors_.foreground),
            0.035,
          )!.toARGB32()
        : baseColors_.muted;
    final secondarySurface = applyTint ? surface : baseColors_.secondary;
    final mutedForeground = applyTint
        ? _ensureContrast(
            Color(baseColors_.mutedForeground),
            Color(surface),
          )
        : Color(baseColors_.mutedForeground);
    final destructive = applyTint
        ? _ensureContrast(
            Color(baseColors_.destructive),
            Color(tintedBackground),
          )
        : Color(baseColors_.destructive);

    return FColors(
      brightness: light ? Brightness.light : Brightness.dark,
      systemOverlayStyle: light
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
      barrier: Color(baseColors_.barrier),
      background: Color(tintedBackground),
      foreground: Color(baseColors_.foreground),
      primary: Color(primaryColors_?.primary ?? baseColors_.primary),
      primaryForeground: Color(
        primaryColors_?.primaryForeground ?? baseColors_.primaryForeground,
      ),
      secondary: Color(secondarySurface),
      secondaryForeground: Color(baseColors_.secondaryForeground),
      muted: Color(surface),
      mutedForeground: mutedForeground,
      destructive: destructive,
      destructiveForeground: Color(baseColors_.destructiveForeground),
      error: Color(baseColors_.error),
      errorForeground: Color(baseColors_.errorForeground),
      card: Color(tintedCard),
      border: Color(baseColors_.border),
      // The downloads accents (warning/converting/completed) ride the
      // ThemeExtension — FColors has no amber/green rungs of its own.
      extensions: [
        DownloadStatusColors.forBrightness(
          light ? Brightness.light : Brightness.dark,
        ),
      ],
    );
  }

  /// The swatch colour that represents a base colour in a palette picker.
  ///
  /// It is the scale's mid-tone (`mutedForeground`), not the background: every
  /// light base paints a white background, so a background swatch would make
  /// all seven bases look identical.
  static Color baseColorSwatch(String base, {required bool light}) {
    final scale = (baseColorsData[base] ?? baseColorsData['zinc'])!;
    return Color((light ? scale.light : scale.dark).mutedForeground);
  }

  /// The swatch of an accent colour name. `'none'` inherits the base colour,
  /// so it has no colour of its own — the picker renders it as the empty dot.
  static Color primaryColorSwatch(String primary, {required bool light}) {
    final pair = primaryColorsData[primary];
    if (pair == null) return const Color(0x00000000);
    return Color(light ? pair.light.primary : pair.dark.primary);
  }

  /// Resolves the [MiruPlatformTheme] (desktop + touch variants) for the given
  /// 2-dimensional [base] and [primary] selection. [tintStrength] controls how
  /// strongly the base hue tints the light `background`/`card` surfaces.
  static MiruPlatformTheme resolveTheme(
    String base,
    String primary, {
    double tintStrength = 0.5,
  }) {
    return MiruPlatformTheme(
      desktop: FThemeData(
        touch: false,
        colors: composeColors(base, primary, true, tintStrength: tintStrength),
      ),
      touch: FThemeData(
        touch: true,
        colors: composeColors(base, primary, true, tintStrength: tintStrength),
      ),
    );
  }

  static MiruPlatformTheme resolveDarkTheme(
    String base,
    String primary, {
    double tintStrength = 0.5,
  }) {
    return MiruPlatformTheme(
      desktop: FThemeData(
        touch: false,
        colors: composeColors(base, primary, false, tintStrength: tintStrength),
      ),
      touch: FThemeData(
        touch: true,
        colors: composeColors(base, primary, false, tintStrength: tintStrength),
      ),
    );
  }

  static FThemeData getThemeData(MiruPlatformTheme theme) {
    // The debug mobile preview renders the app inside a phone-sized
    // MediaQuery while the desktop window keeps its real size — the theme
    // must follow the PREVIEW width (touch tokens), not the window's.
    final previewWidth = mobilePreviewWidth;
    if (previewWidth != null) {
      final breakpoints = theme.desktop.breakpoints;
      return previewWidth < breakpoints.sm ? theme.touch : theme.desktop;
    }
    final views = PlatformDispatcher.instance.views;
    if (views.isEmpty) {
      // No views available (e.g. during headless testing or early startup).
      return theme.desktop;
    }
    final FlutterView view = views.first;
    final Size physicalSize = view.physicalSize;
    final double devicePixelRatio = view.devicePixelRatio;
    final double width = physicalSize.width / devicePixelRatio;
    final breakpoints = theme.desktop.breakpoints;
    return switch (width) {
      _ when width < breakpoints.sm => theme.touch,
      _ => theme.desktop,
    };
  }

  /// When the debug mobile preview is active, the width the theme should
  /// resolve against (touch tokens below `breakpoints.sm`) instead of the
  /// real desktop window's. `null` = no preview, resolve normally. Set
  /// exclusively through [ApplicationController.setMobilePreviewWidth].
  static double? mobilePreviewWidth;
}
