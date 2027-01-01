import 'dart:math' as math;

import 'package:flutter/services.dart';

import 'package:miru_alpha/utils/core/device_util.dart';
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

  /// Darkens [fg] toward black in 2 % steps until it reaches [min]:1 on
  /// [bg] (4.5 = WCAG text floor).
  static Color _ensureContrast(Color fg, Color bg, [double min = 4.5]) {
    var c = fg;
    for (var i = 0; i < 80 && _contrast(c, bg) < min; i++) {
      c = Color.lerp(c, const Color(0xFF000000), 0.02)!;
    }
    return c;
  }

  /// Light fills (chips, selected rows, skeletons, tracks) and lines on the
  /// page. forui's own are 1.10 and 1.27 on white; the tint took them to 1.07
  /// and 1.13, and cards to 1.00, so controls melted into the page.
  static const double _lightFill = 1.22, _lightLine = 1.4;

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
    // Cards keep a quarter of the tint: lighter than the page, so cards,
    // fields, menus and dialogs lift off it.
    final tintedCard = applyTint
        ? _blend(baseColors_.card, baseColors_.border, t / 4)
        : baseColors_.card;

    // Measured against the page at any tint, or a strong tint hides them.
    final page = Color(tintedBackground);
    final fill = light
        ? _ensureContrast(Color(baseColors_.secondary), page, _lightFill)
        : Color(baseColors_.secondary);
    final line = light
        ? _ensureContrast(Color(baseColors_.border), page, _lightLine)
        // White at 14 %, 1.4:1 like the light one (forui: 10 %, 1.26:1).
        : Color(baseColors_.border).withAlpha(0x24);
    // Text that also sits on a fill keeps 4.5:1 there.
    final mutedForeground = light
        ? _ensureContrast(Color(baseColors_.mutedForeground), fill)
        : Color(baseColors_.mutedForeground);
    final destructive = light
        ? _ensureContrast(Color(baseColors_.destructive), fill)
        : Color(baseColors_.destructive);
    final error = light
        ? _ensureContrast(Color(baseColors_.error), fill)
        : Color(baseColors_.error);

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
      secondary: fill,
      secondaryForeground: Color(baseColors_.secondaryForeground),
      muted: fill,
      mutedForeground: mutedForeground,
      destructive: destructive,
      destructiveForeground: Color(baseColors_.destructiveForeground),
      error: error,
      errorForeground: Color(baseColors_.errorForeground),
      card: Color(tintedCard),
      border: line,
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
    // finger sizes at any width: tablet, phone on its side, preview frame
    if (DeviceUtil.isTouch) return theme.touch;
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

  /// Width of the debug preview frame; non-null makes the app a touch device
  /// ([DeviceUtil.isTouch]). `null` = no preview, resolve normally. Set
  /// exclusively through [ApplicationController.setMobilePreviewWidth].
  static double? mobilePreviewWidth;
}
