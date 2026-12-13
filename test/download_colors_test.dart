// The downloads semantic accents must ride the theme's ThemeExtension: a
// widget-side hex can never re-theme. Guards the extension registration
// (composeColors injects it) and the fallback path (a bare FColors without
// the extension still resolves instead of throwing).
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart' show Color, Brightness;
import 'package:miru_alpha/utils/theme/download_colors.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

void main() {
  test('composeColors injects the DownloadStatusColors extension', () {
    final colors = ThemeUtils.composeColors('neutral', 'none', false);
    final ext = colors.extensions.whereType<DownloadStatusColors>().toList();
    expect(ext, hasLength(1));
    // The dark ramp carries the design's amber/green hexes.
    expect(ext.single.warning, const Color(0xFFF59E0B));
    expect(ext.single.converting, const Color(0xFFD97706));
    expect(ext.single.completed, const Color(0xFF16A34A));
  });

  test('the extension getter resolves through the composed theme', () {
    final colors = ThemeUtils.composeColors('neutral', 'none', false);
    expect(colors.download.warning, const Color(0xFFF59E0B));
    expect(colors.download.completed, const Color(0xFF16A34A));
  });

  test('light mode gets the light ramp', () {
    final colors = ThemeUtils.composeColors('neutral', 'none', true);
    expect(colors.download.warning, const Color(0xFFB45309));
    expect(colors.download.completed, const Color(0xFF15803D));
  });

  test('a bare FColors without the extension falls back, not throws', () {
    // A direct FColors construction (no extensions carried) must still
    // resolve — the fallback uses the brightness-default ramp.
    final colors = FColors(
      brightness: Brightness.dark,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      barrier: Color(0x00000000),
      background: Color(0xFF0A0A0A),
      foreground: Color(0xFFFAFAFA),
      primary: Color(0xFFE5E5E5),
      primaryForeground: Color(0xFF171717),
      secondary: Color(0xFF262626),
      secondaryForeground: Color(0xFFFAFAFA),
      muted: Color(0xFF262626),
      mutedForeground: Color(0xFFA1A1A1),
      destructive: Color(0xFFFF6467),
      destructiveForeground: Color(0xFFFAFAFA),
      error: Color(0xFFFF6467),
      errorForeground: Color(0xFFFAFAFA),
      card: Color(0xFF171717),
      border: Color(0x1AFFFFFF),
    );
    expect(colors.download.warning, const Color(0xFFF59E0B));
  });
}
