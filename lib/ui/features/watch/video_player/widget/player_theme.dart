import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

/// Dark touch theme for everything painted on the video. The canvas is black
/// in both app themes, so light-theme ink vanished there (1.0x chip: 1.16:1).
/// A phone on its side is wide enough for the app's desktop theme, whose
/// sizes are for a mouse.
class PlayerTheme extends StatelessWidget {
  const PlayerTheme({super.key, required this.child});

  final Widget child;

  static final _cache = Expando<FThemeData>();

  static FThemeData of(FThemeData host) {
    return _cache[host] ??= host.colors.brightness == Brightness.dark
        ? FThemeData(touch: true, colors: host.colors)
        : _dark(host.colors);
  }

  static FThemeData _dark(FColors host) {
    final dark = ThemeUtils.composeColors('zinc', 'none', false);
    // accent kept when it reads on black, else the dark base's own
    final keep = contrastRatio(host.primary, const Color(0xFF000000)) >= 4.5;
    return FThemeData(
      touch: true,
      colors: keep
          ? dark.copyWith(
              primary: host.primary,
              primaryForeground: host.primaryForeground,
            )
          : dark,
    );
  }

  @override
  Widget build(BuildContext context) =>
      FTheme(data: of(context.theme), child: child);
}
