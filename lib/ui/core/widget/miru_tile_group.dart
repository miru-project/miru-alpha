/// The tile group: the list wrapper that organizes [MiruTile] rows into one
/// bordered surface with hairlines between them.
///
/// This is the organization half of the tile pair — [MiruTile] is one row's
/// skeleton, [MiruTileGroup] decides how a set of rows reads as ONE list
/// (the surface, the separators, the section label). Like the tile, the
/// group owns only geometry: the rows' content stays the caller's.
library;

import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/widget/miru_tile.dart';

/// How the group's rows are separated.
enum MiruTileDivider {
  /// A 1px hairline from edge to edge of the group.
  full,

  /// No separator — the rows read as one continuous block.
  none,
}

/// A bordered, radius-10 group of [MiruTile] rows separated by hairlines,
/// with an optional section label above.
///
/// Like forui's `FTileGroup`, the ROWS never carry a radius of their own:
/// a row is rounded only when it is the group's ONLY row (any row with
/// `i > 0 || i < last` is square), and the frame's rounded clip does all
/// the corner work — the same rule forui's item applies
/// (`index == 0 && globalLast`). [maxHeight] caps the whole group and makes
/// it scroll INSIDE its own rounded frame — the caller never wraps the
/// group in its own scroll view, which would clip the rounded corners
/// against a square viewport.
class MiruTileGroup extends StatelessWidget {
  const MiruTileGroup({
    super.key,
    required this.children,
    this.divider = MiruTileDivider.full,
    this.label,
    this.labelGap = 8,
    this.maxHeight = double.infinity,
    this.surfaceColor,
    this.borderColor,
    this.dividerColor,
  }) : assert(
         children.length > 0,
         'A tile group organizes rows; an empty group has nothing to organize.',
       );

  /// The group's rows, in display order. Each child is normally a
  /// [MiruTile], but any widget that wants to live in the list is allowed —
  /// the group does not reach into its children.
  final List<Widget> children;

  /// The separator between adjacent rows. Defaults to a full hairline.
  final MiruTileDivider divider;

  /// An optional muted section label rendered ABOVE the surface.
  final String? label;

  /// Gap between the label and the surface.
  final double labelGap;

  /// The group's height cap. Beyond it the group scrolls inside its own
  /// rounded frame (forui's `FTileGroup.maxHeight`), instead of the frame
  /// growing or a square outer viewport clipping the corners.
  final double maxHeight;

  /// Surface fill; defaults to forui's card color.
  final Color? surfaceColor;

  /// Border color; defaults to forui's border.
  final Color? borderColor;

  /// Separator color; defaults to forui's border.
  final Color? dividerColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final radius = BorderRadius.circular(10);
    final last = children.length - 1;
    final rows = <Widget>[
      for (var i = 0; i < children.length; i++) ...[
        if (i > 0 && divider == MiruTileDivider.full)
          FDivider(
            style: .delta(
              color: dividerColor ?? colors.border,
              padding: const EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
            ),
          ),
        // A row is ROUNDED only when it is the group's ONLY row — forui's
        // `index == 0 && globalLast` rule, the same one the user pinned:
        // any row of a multi-row group (i > 0 || i < last) is square, and
        // the frame's rounded clip does all the corner work.
        ClipRRect(
          borderRadius: i == 0 && i == last ? radius : BorderRadius.zero,
          child: children[i],
        ),
      ],
    ];

    final list = SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: rows,
      ),
    );

    // The cap must SIZE the frame, not only constrain it: a scrollable
    // child expands into any incoming height (2400 in the probe) unless
    // the frame is given a tight one, which is what let the frame paint
    // square over the rounded rows. Tight-height hosts (Align, a fixed
    // box) hand the group the bounded height; a loose host gets exactly
    // [maxHeight] here. Either way the frame clips its own rounded
    // corners (Clip.antiAlias on the Container), so the content never
    // paints past them while scrolled.
    final framed = Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: surfaceColor ?? colors.card,
        border: Border.all(color: borderColor ?? colors.border),
        borderRadius: radius,
      ),
      clipBehavior: Clip.antiAlias,
      child: list,
    );

    if (label == null) return framed;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label!,
          style: context.theme.typography.body.xs.copyWith(
            color: colors.mutedForeground,
          ),
        ),
        SizedBox(height: labelGap),
        framed,
      ],
    );
  }
}
