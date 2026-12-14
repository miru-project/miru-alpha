/// The generic tile builder: the row skeleton every list-style surface
/// composes from — a leading mark, a title (and optional subtitle) column
/// that flexes, a trailing control, and an optional secondary row below.
///
/// The slot CONTENT is the caller's business: a feature builds its own
/// badges, buttons and pills and hands them to the slots here, so the
/// geometry (padding, gaps, the flexing text column) lives in exactly one
/// place and the feature-specific composition lives in the feature.
library;

import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Material, MaterialType;

/// One tile row: `leading · [title / subtitle] · trailing`, with `below`
/// rendered full-width under the row.
class MiruTile extends StatelessWidget {
  const MiruTile({
    super.key,
    this.leading,
    required this.title,
    this.subtitle,
    this.trailing,
    this.below,
    this.padding = const EdgeInsets.fromLTRB(12, 8, 12, 8),
    this.gap = 8,
    this.subtitleGap = 3,
    this.belowGap = 6,
  });

  /// The row's leading mark (a logo chip, an avatar, an icon box). Null
  /// starts the row at the title.
  final Widget? leading;

  /// The tile's title line — usually `Text`, or a Row the caller composed
  /// with a badge after it. It flexes: a long title ellipsises before the
  /// trailing control is squeezed.
  final Widget title;

  /// The muted meta line under the title. Null drops the line and the gap.
  final Widget? subtitle;

  /// The row's trailing control (a button, a chevron, a badge). Null ends
  /// the row at the text column.
  final Widget? trailing;

  /// A secondary row rendered full-width BELOW the identity row (quick
  /// status pills, an action line). Null drops it and the gap.
  final Widget? below;

  /// The row's own padding.
  final EdgeInsetsGeometry padding;

  /// Gap between the leading mark and the text column.
  final double gap;

  /// Gap between the title and the subtitle.
  final double subtitleGap;

  /// Gap between the identity row and [below].
  final double belowGap;

  @override
  Widget build(BuildContext context) {
    // A Material ancestor: forui's FCard/FBadge paint their own surfaces but
    // set NO DefaultTextStyle, so a tile rendered inside one (the library's
    // tile group, the hub's list card) inherited the framework's fallback
    // text style — red text with a YELLOW DOUBLE UNDERLINE. The tile is the
    // app's row skeleton, so it owns the text style its rows inherit.
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ?leading,
                if (leading != null) SizedBox(width: gap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      title,
                      if (subtitle != null) ...[
                        SizedBox(height: subtitleGap),
                        subtitle!,
                      ],
                    ],
                  ),
                ),
                ?trailing,
              ],
            ),
            ?below,
          ],
        ),
      ),
    );
  }
}
