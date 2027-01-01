import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// One selectable entry of a [MiruSegmentedControl].
class MiruSegment<T> {
  const MiruSegment({required this.value, required this.label, this.icon});

  final T value;
  final String label;

  /// Optional leading glyph (e.g. a view-mode's grid/list pictogram),
  /// drawn in the segment variant's own foreground colour.
  final IconData? icon;
}

/// FORUI-style segmented control — the dashboard mock's media-type tablist.
///
/// FORUI ships no segmented control (its `FTabs` is an underline tab bar, a
/// different shape), so this composes forui's own primitives: an inset track
/// one step below the page (`colors.background` + border, radius
/// `style.borderRadius.sm`) holding equal segments that are plain
/// [FButton]s — `primary` when selected, `ghost` otherwise — keeping forui's
/// own radius and squircle shape. Segment height follows the HTML reference:
/// 32px segments inside a 42px track. The mock's flex-1 equal segments are
/// preserved on common phone widths; below the tracked minimum the strip
/// scrolls horizontally instead of squeezing labels.
///
/// [dense] switches to the shell header's compact tab bar (refined mock):
/// 24px segments (14px labels, `px-3`) in a `p-0.5` track, laid out at
/// intrinsic width — no flex sizing, no scroll fallback.
///
/// [intrinsicWidth] keeps the full-size segments (32px, 14px labels — forui's
/// own `.xs` button scale) but lays the track out at its labels' width, the
/// way a toolbar's inline tab run sits between other controls; without it the
/// flex track stretches to whatever width the row hands it.
class MiruSegmentedControl<T> extends StatelessWidget {
  const MiruSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onSelected,
    this.selectedVariant = FButtonVariant.primary,
    this.unselectedVariant = FButtonVariant.ghost,
    this.selectionMarkers = false,
    this.dimUnselectedText = false,
    this.trackColor,
    this.trackBorderColor,
    this.dense = false,
    this.denseSegmentHeight = 24,
    this.intrinsicWidth = false,
    this.iconOnly = false,
  });

  final List<MiruSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onSelected;

  /// The active segment's variant. `primary` (default) is the dashboard
  /// mock's solid fill; `secondary` is a container fill — on a dark surface
  /// a near-white primary block reads as "raised, clickable" rather than
  /// "selected" (UX-review on dark-mode state clarity).
  final FButtonVariant selectedVariant;

  /// The inactive segment's variant. `ghost` (default) keeps the dashboard
  /// mock's bare text on the inset track; `outline` adds a border stroke so
  /// the active state stays unambiguous on low-contrast surfaces.
  final FButtonVariant unselectedVariant;

  /// Draws a radio marker in front of every label: a filled dot on the
  /// selected segment, an empty ring on the others. The marker inherits the
  /// variant's own foreground colour.
  final bool selectionMarkers;

  /// Renders each segment as its [MiruSegment.icon] glyph alone.
  ///
  /// The label is still used for semantics, so screen readers keep the name.
  /// Segments without an icon fall back to their label, because an icon-only
  /// control with an empty segment would be an invisible tap target.
  final bool iconOnly;

  /// Softens the inactive labels (semi-transparent) so the selected segment
  /// carries the emphasis.
  final bool dimUnselectedText;

  /// The inset track's fill. Defaults to `colors.background` — the mock's
  /// darkest inset — which vanishes on surfaces that are already
  /// `colors.background` (e.g. a bottom sheet); pass `colors.card` there.
  final Color? trackColor;

  /// The track's outline. Defaults to `colors.border`, which is a
  /// semi-transparent white on dark surfaces and nearly disappears against a
  /// `muted` fill; pass a heavier tone when the group must read as one
  /// discrete control.
  final Color? trackBorderColor;

  /// Narrowest segment that keeps the widest label un-truncated. Below
  /// `segments.length * this + gaps` the track scrolls (320px-class
  /// screens); at 360px+ the segments stay equal and flex-1 like the mock.
  static const double minSegmentWidth = 78;

  /// The shell header's compact tab-bar geometry (refined mock): 24px
  /// segments, 14px labels, intrinsic-width track.
  final bool dense;

  /// [dense] only; the track adds 4.
  final double denseSegmentHeight;

  /// Full-size segments laid out at intrinsic width (see the class docs).
  final bool intrinsicWidth;

  static const _gap = 4.0;

  /// Track padding. Icon-only tracks tighten to 2px so the two glyphs read as
  /// one binary pair instead of two isolated buttons.
  double get _effectiveGap => iconOnly ? 2.0 : _gap;
  double get _effectiveTrackPadding => iconOnly ? 2.0 : _trackPadding(dense);
  static double _trackPadding(bool dense) => dense ? 2.0 : 4.0;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final inline = dense || intrinsicWidth;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: trackColor ?? colors.background,
        borderRadius: context.theme.style.borderRadius.sm,
        border: Border.all(color: trackBorderColor ?? colors.border),
      ),
      child: Padding(
        padding: EdgeInsets.all(_effectiveTrackPadding),
        child: inline
            ? Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (i, segment) in segments.indexed) ...[
                    // FButton's content row carries its own Flexible, so an
                    // IntrinsicWidth wrapper under-measures the segment (the
                    // label ellipsises to the flex minimum). Measure the
                    // label with a TextPainter and pin the width instead —
                    // the same budget trick SearchPill uses.
                    //
                    // Flexible with a loose fit: when the surrounding layout
                    // squeezes the track below the pinned widths a bare
                    // SizedBox is clamped child-by-child and each button ends
                    // up narrower than its own content, which overflows inside
                    // FButton. Loose Flexible lets the row shrink the segments
                    // together (and the labels ellipsise) instead.
                    Flexible(
                      fit: FlexFit.loose,
                      child: SizedBox(
                        width: _segmentWidth(context, segment),
                        child: _segment(context, segment),
                      ),
                    ),
                    if (i != segments.length - 1)
                      SizedBox(width: _effectiveGap),
                  ],
                ],
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  // An unbounded maxWidth (a Row sibling slot, a scroll
                  // view) must take the scroll path: `infinity >= needed`
                  // would otherwise claim "fits" and hand Expanded children
                  // infinite constraints — the classic non-zero-flex crash.
                  final fits =
                      constraints.maxWidth.isFinite &&
                      constraints.maxWidth >=
                          segments.length * minSegmentWidth +
                              (segments.length - 1) * _effectiveGap;
                  final row = Row(
                    children: [
                      for (final (i, segment) in segments.indexed) ...[
                        if (fits)
                          Expanded(child: _segment(context, segment))
                        else
                          SizedBox(
                            width: minSegmentWidth,
                            child: _segment(context, segment),
                          ),
                        if (i != segments.length - 1)
                          SizedBox(width: _effectiveGap),
                      ],
                    ],
                  );
                  return fits
                      ? row
                      : SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: row,
                        );
                },
              ),
      ),
    );
  }

  TextStyle _labelStyle(BuildContext context) {
    final body = context.theme.typography.body;
    return dense ? body.sm : body.xs;
  }

  /// The width one segment needs: its label measured at the style the segment
  /// actually renders, plus the leading glyph and the variant's horizontal
  /// padding.
  ///
  /// The measurement must use the SAME typography the builder paints with
  /// ([_labelStyle]) — measuring `body.xs2` here while rendering
  /// `body.xs` left every dense segment a few pixels short, which is what made
  /// the labels overflow their buttons.
  double _segmentWidth(BuildContext context, MiruSegment<T> segment) {
    final style = _labelStyle(context);
    // Icon-only segments measure the glyph alone; the label is still painted
    // for semantics but takes no width.
    if (iconOnly && segment.icon != null) {
      // 16px glyph + 2x9 horizontal padding + a pixel of slack.
      return 16.0 + 18.0 + 1.0;
    }
    final painter = TextPainter(
      text: TextSpan(
        text: segment.label,
        // the painted Text inherits these (e.g. the ambient letter
        // spacing); measuring without them clipped the label
        style: DefaultTextStyle.of(context).style
            .merge(style.copyWith(fontWeight: FontWeight.w600)),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final glyph = (segment.icon != null || selectionMarkers)
        ? (dense ? 12.0 : 14.0) + 4
        : 0.0;
    // A couple of pixels of slack: the TextPainter's width and the laid-out
    // line differ by a fraction (edge antialiasing, weight resolution), and a
    // budget that matches the measurement exactly still ellipsises the label.
    return painter.width + (dense ? 24 : 20) + glyph + 4;
  }

  Widget _segment(BuildContext context, MiruSegment<T> segment) {
    final selected = segment.value == this.selected;
    // Nested-radius geometry: the track's radius is `sm` (8) with 4px
    // padding, so a segment at the default `md` (10) bulged past the
    // track's corners. The segment takes `xs2` (4) — the correct inner
    // token (8 − 4) — while keeping forui's squircle shape and variant
    // colours.
    final radii = context.theme.style.borderRadius;
    // Own semantics node per segment: FButton/FTappable hard-set
    // selected:false internally (their merge would swallow an outer flag),
    // so carry label + button role + selected state here and exclude the
    // inner node — screen readers get a real selected radio-chip.
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      excludeSemantics: true,
      label: segment.label,
      onTap: () => onSelected(segment.value),
      child: FButton(
        variant: selected ? selectedVariant : unselectedVariant,
        size: .sm,
        onPress: () => onSelected(segment.value),
        semanticsLabel: segment.label,
        // Radio marker: filled dot on the selected segment, empty ring on the
        // others. The icon inherits the variant's own foreground colour from
        // the button's IconTheme.
        prefix: selectionMarkers
            ? Icon(
                selected ? FLucideIcons.circleDot : FLucideIcons.circle,
                size: 12,
              )
            : (segment.icon != null && !iconOnly
                  ? Icon(segment.icon, size: dense ? 12 : 14)
                  : null),
        style: .delta(
          contentStyle: FButtonContentStyleDelta.delta(
            // dense sits in the top bar: unselected labels match its muted text
            textStyle: dense && !selected
                ? .delta([
                    .all(.delta(color: context.theme.colors.mutedForeground)),
                    .match({
                      .hovered,
                      .pressed,
                    }, .delta(color: context.theme.colors.foreground)),
                  ])
                : null,
            // Default HTML ref: a `py-1.5` (6px) segment around the 20px
            // label-md line = 32px, inside a `p-1` + border track = 42px
            // total. FORUI's own touch `.sm` measures 42px per segment (v12
            // padding + 18px label + 40 min) — the content box, not the size
            // variant, is what pins the height: 18px label + 2×7 = 32.
            // Dense (shell header tab bar): the mock's `px-3 py-1` around a
            // label = 24px, inside a `p-0.5` track.
            //
            // Icon-only swaps to a fixed square-ish segment: a 16px glyph on
            // 9px horizontal / 7px vertical padding = 34x30, matching the
            // 36px track other toolbar controls sit at. The label padding
            // above leaves the glyphs floating in far too much space.
            constraints: BoxConstraints(
              minHeight: iconOnly ? 30 : (dense ? denseSegmentHeight : 32),
            ),
            padding: EdgeInsetsGeometryDelta.value(
              iconOnly
                  ? const EdgeInsets.symmetric(horizontal: 9, vertical: 7)
                  : EdgeInsets.symmetric(
                      horizontal: dense ? 12 : 10,
                      vertical: dense ? 2 : 7,
                    ),
            ),
          ),
          decoration: FVariantsDelta.delta([
            FVariantOperation.all(
              DecorationDelta.shapeDelta(
                shape: RoundedSuperellipseBorder(borderRadius: radii.xs2),
              ),
            ),
          ]),
        ),
        // The label borrows the variant's own text colour (typography tokens
        // bake in colors.foreground, which vanishes on the primary fill) and
        // opts into shrinking: FButton's content row is not flexible, so a
        // bare Text overflows instead of ellipsising.
        builder: (context, style, textStyle, iconStyle, progressStyle, child) {
          final labelStyle = _labelStyle(context).copyWith(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: dimUnselectedText && !selected
                ? textStyle.color?.withValues(alpha: 0.65)
                : textStyle.color,
          );
          // Icon-only: the glyph takes the slot the label would have used.
          // Segments with no icon keep their text rather than turning into an
          // empty tap target.
          if (iconOnly && segment.icon != null) {
            return Semantics(
              selected: selected,
              child: Icon(segment.icon, size: 16),
            );
          }
          final label = Text(
            segment.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: labelStyle,
          );
          // The label must be able to shrink inside its segment. FButton's
          // content row is not flexible, so a bare Text overflows as soon as
          // the pinned segment width comes up a pixel short of the label
          // (the reported "All" 15px label in a 12.5px cell). Wrapping it in
          // Flexible lets the label ellipsise instead — the same treatment the
          // flex path already gives it.
          return Flexible(
            child: Semantics(selected: selected, child: label),
          );
        },
      ),
    );
  }
}
