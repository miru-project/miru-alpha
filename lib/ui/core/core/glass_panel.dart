import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.blurSigma = 24,
    this.color,
    this.borderColor,
    this.borderWidth = 1,
  });

  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final double blurSigma;

  /// Null: the theme's panel, dark glass or near-opaque card.
  final Color? color;
  final Color? borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    final theme = FTheme.of(context);
    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          decoration: BoxDecoration(
            color:
                color ??
                (theme.colors.brightness == Brightness.dark
                    ? const Color(0x99121212)
                    : theme.colors.card.withValues(alpha: 0.94)),
            border: Border.all(
              color: borderColor ?? theme.colors.border,
              width: borderWidth,
            ),
            borderRadius: borderRadius,
          ),
          child: child,
        ),
      ),
    );
  }
}
