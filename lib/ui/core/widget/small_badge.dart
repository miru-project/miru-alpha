import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';

import 'package:forui/forui.dart';

/// The app's badge everywhere a bare [FBadge] would be typed out: forui's own
/// badge geometry (label, padding and shape inherit from the theme) with two
/// additions — [labelColor] tints the label (semantic count accents) while
/// keeping the variant's surface, and [onPress] wraps the badge in a tap
/// surface (FBadge itself is display-only).
class SmallBadge extends StatelessWidget {
  const SmallBadge({
    super.key,
    required this.label,
    this.variant = FBadgeVariant.secondary,
    this.onPress,
    this.labelColor,
    this.onCover = false,
    this.dense = false,
  });

  final String label;
  final FBadgeVariant variant;
  final VoidCallback? onPress;

  /// Overrides the label colour (e.g. semantic count accents on the shell
  /// sidebar); the variant's own surface/border stay untouched.
  final Color? labelColor;

  /// Sits the badge on top of artwork.
  ///
  /// The variant's own surface is opaque and tuned for a plain card, so over a
  /// cover it loses contrast against bright art. This swaps it for a frosted
  /// pane (translucent fill + blur + hairline border) that keeps the artwork
  /// readable underneath instead of punching a solid block out of it.
  final bool onCover;

  /// Restores the pre-shell compact geometry (h6/v2 padding, `body.xs2`
  /// label) for surfaces that stack many chips — the theme geometry the
  /// badge inherits by default is tuned for the desktop search and extension
  /// tables and reads oversized on a mobile chip row.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    // forui's TextStyleDelta marks "keep" with SENTINEL defaults, so an
    // explicit `null` CLEARS the field. Passing `color: labelColor` with no
    // label colour wiped the variant's foreground and the text fell back to
    // the surrounding DefaultTextStyle (a muted tile subtitle) — near-
    // invisible on the secondary fill. Only name the fields that change.
    final xs2 = context.theme.typography.body.xs2.fontSize;
    final TextStyleDelta? denseLabel = switch ((dense, labelColor)) {
      (false, null) => null,
      (false, final Color c) => .delta(color: c),
      (true, null) => .delta(fontSize: xs2, fontWeight: FontWeight.w500),
      (true, final Color c) => .delta(
        color: c,
        fontSize: xs2,
        fontWeight: FontWeight.w500,
      ),
    };
    final badge = FBadge(
      variant: variant,
      style: onCover
          ? .delta(
              decoration: .boxDelta(
                color: colors.background.withAlpha(165),
                border: Border.fromBorderSide(BorderSide(color: colors.border)),
                borderRadius: BorderRadius.circular(6),
              ),
              padding: EdgeInsetsGeometryDelta.value(
                EdgeInsets.symmetric(
                  horizontal: dense ? 6 : 8,
                  vertical: dense ? 2 : 4,
                ),
              ),
              labelTextStyle: .delta(
                fontSize: dense
                    ? context.theme.typography.body.xs2.fontSize
                    : 11,
                height: 1,
                fontWeight: dense ? FontWeight.w500 : FontWeight.w600,
                color: labelColor ?? colors.foreground,
              ),
            )
          : .delta(
              padding: dense
                  ? EdgeInsetsGeometryDelta.value(
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    )
                  : null,
              labelTextStyle: denseLabel,
            ),
      child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
    );

    final Widget surfaced = onCover
        ? ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
              child: badge,
            ),
          )
        : badge;

    if (onPress == null) return surfaced;
    return FTappable(onPress: onPress, child: surfaced);
  }
}

/// A [SmallBadge] pinned to a square footprint, for the design's square
/// chips: the queue rank (`#1`) and the episode ordinal (`01`).
///
/// forui FIRST: this is still the [FBadge] primitive -- only its padding is
/// overridden. The default FBadge padding is 10px on each side, so inside a
/// 28px square it leaves 8px for the label and the text renders as a 4px
/// sliver. The padding has to go for the badge to fill its box.
class SquareBadge extends StatelessWidget {
  const SquareBadge({
    super.key,
    required this.label,
    required this.size,
    this.variant = FBadgeVariant.secondary,
  });

  final String label;
  final double size;
  final FBadgeVariant variant;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: FBadge(
        variant: variant,
        style: .delta(
          padding: EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
          labelTextStyle: .delta(height: 1),
        ),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}
