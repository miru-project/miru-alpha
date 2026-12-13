// The downloads area's semantic accents, as a material_ui/forui
// ThemeExtension on FColors.
//
// FColors' five groups (primary/secondary/muted/destructive/error) carry no
// amber or green ramp, and the design's status vocabulary needs three more
// hues than the ladder holds: the budget-tight warning, the converting
// state, and the completed state. The forui-native mechanism for extra
// semantic colors is a ThemeExtension on FColors
// (FColors(extensions: [...]) + colors.extension<T>()) — the same pattern
// the FColors docs give for "BrandColors".
//
// Callers read them through the convenience getter:
//   context.theme.colors.download.warning / .converting / .completed
// so a future user-theme override swaps the values in ONE place (the
// extension constructor) and every screen follows.
//
// ThemeExtension comes from material_ui's re-export — the same library
// forui's FColors imports it from, so this extension type-identifies with
// FColors' own extension slots. Color/Brightness are dart:ui types.
import 'dart:ui' show Brightness, Color;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show ThemeExtension;

/// The downloads-area accent ramp that [FColors] has no rungs for.
class DownloadStatusColors extends ThemeExtension<DownloadStatusColors> {
  const DownloadStatusColors({
    required this.warning,
    required this.converting,
    required this.completed,
  });

  /// Budget-tight / attention amber — the design's `#F59E0B` guardrail and
  /// issue-chip accent, light enough for a tinted wash over the surface.
  final Color warning;

  /// FFmpeg conversion state — a deeper amber than [warning]: it marks WORK
  /// (the unit is being transcoded), not a budget condition.
  final Color converting;

  /// Finished / saved green — the design's `#16A34A` completed accent.
  final Color completed;

  /// The default ramp, per brightness. These are the design's own hexes; a
  /// user theme that wants different values constructs the extension and
  /// passes it through [ThemeUtils.composeColorsWithExtensions].
  factory DownloadStatusColors.forBrightness(Brightness brightness) =>
      brightness == Brightness.light
          ? const DownloadStatusColors(
              warning: Color(0xFFB45309),
              converting: Color(0xFFB45309),
              completed: Color(0xFF15803D),
            )
          : const DownloadStatusColors(
              warning: Color(0xFFF59E0B),
              converting: Color(0xFFD97706),
              completed: Color(0xFF16A34A),
            );

  @override
  DownloadStatusColors copyWith({
    Color? warning,
    Color? converting,
    Color? completed,
  }) => DownloadStatusColors(
    warning: warning ?? this.warning,
    converting: converting ?? this.converting,
    completed: completed ?? this.completed,
  );

  @override
  DownloadStatusColors lerp(covariant DownloadStatusColors? other, double t) {
    if (other == null) return this;
    return DownloadStatusColors(
      warning: Color.lerp(warning, other.warning, t)!,
      converting: Color.lerp(converting, other.converting, t)!,
      completed: Color.lerp(completed, other.completed, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is DownloadStatusColors &&
      warning == other.warning &&
      converting == other.converting &&
      completed == other.completed;

  @override
  int get hashCode => Object.hash(warning, converting, completed);

  @override
  String toString() =>
      'DownloadStatusColors(warning: $warning, converting: $converting, '
      'completed: $completed)';
}

/// The themed accessor: `context.theme.colors.download.warning`.
extension FColorsDownloadStatus on FColors {
  /// The downloads-area accents. Falls back to the brightness-default ramp
  /// when the active theme was built without the extension (older themes,
  /// test harnesses that build FColors directly) so a missing extension can
  /// never crash a screen.
  DownloadStatusColors get download {
    for (final ext in extensions) {
      if (ext is DownloadStatusColors) return ext;
    }
    return DownloadStatusColors.forBrightness(brightness);
  }
}
