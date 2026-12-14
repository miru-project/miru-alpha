import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/download/downloads_spacing.dart';
import 'package:miru_alpha/utils/theme/download_colors.dart';

/// The budget-warning accent for the guardrail's tight state, read from the
/// active theme's [DownloadStatusColors] extension (FColors carries no amber
/// rung — the accent lives in the theme, not in a widget-side hex). Kept as
/// a helper so existing call sites read the same without importing the
/// extension file.
Color downloadWarningColor(FThemeData theme) => theme.colors.download.warning;

/// The sticky header every downloads screen carries: title with an optional
/// muted count, and a trailing action.
///
/// It matches the app's OTHER pushed pages (History, Extension detail) and
/// the Favorite tab: the same `scaffoldStyle.headerDecoration` surface and
/// the same bold 24px title, so the downloads screens read as one app with
/// the pages beside them rather than as their own vocabulary.
///
/// [showBack] is false on the TAB screens (the hub) and true on the pages
/// PUSHED onto it (queue, library, series): a tab has nowhere to go back to,
/// so a chevron there would offer a dead affordance. The Favorite tab is the
/// reference for that.
class DownloadsScreenHeader extends StatelessWidget {
  const DownloadsScreenHeader({
    super.key,
    required this.title,
    this.count,
    this.subtitle,
    this.trailing,
    this.showBack = true,
    this.subtitleBelow = false,
  });

  final String title;

  /// Muted count beside the title (queue depth, library entries).
  final String? count;

  /// A second muted figure after the count (e.g. the stored size).
  ///
  /// It rides here rather than on the chip row: metadata inline with the
  /// carousel squeezed the pills and broke the symmetry with the Favorites
  /// tab's tag rail.
  final String? subtitle;
  final Widget? trailing;

  /// Whether the back chevron is drawn. False on a tab-root page.
  final bool showBack;

  /// Puts [subtitle] on its OWN line under the title instead of inline
  /// beside it.
  ///
  /// The design's full-queue header stacks: the page title on the first
  /// line, the "28 series \u00b7 1,456 items" summary under it. Inline,
  /// the two figures plus the title overflowed the header's row (the
  /// title has to share 236px with the Select button's neighbour).
  final bool subtitleBelow;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    // The design's `text-label-sm`: 11px on a 14px line, weight 500.
    // forui's xs2 rung is 10px on touch and inherits the body's regular,
    // so the header's summary rendered a step smaller and a step lighter
    // than the mock's.
    Widget? mutedFigure(String value) => Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Text(
        value,
        style: typography.body.xs2.copyWith(
          fontSize: 11,
          height: 14 / 11,
          fontWeight: FontWeight.w500,
          color: colors.mutedForeground,
        ),
      ),
    );

    final countText = count == null ? null : mutedFigure(count!);
    final subtitleText = subtitle == null ? null : mutedFigure(subtitle!);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.theme.colors.background,
        border: Border(
          bottom: BorderSide(color: context.theme.colors.border, width: 1),
        ),
      ),
      child: Padding(
        // The design's back button hangs 8px into the header's gutter
        // (the mock's `-ml-2`), so a page WITH a back button starts its
        // gutter at 8 and the 44px button box supplies the other 8 --
        // a negative padding is illegal in Flutter, so the overhang
        // lives in the gutter itself.
        padding: EdgeInsets.fromLTRB(
          showBack ? kDownloadPageGutter - 8 : kDownloadPageGutter,
          8,
          kDownloadPageGutter,
          8,
        ),
        child: Row(
          children: [
            if (showBack) ...[
              const HeaderBack(),
              // The design's `gap-gutter-xs` (4px) between the back
              // button and the title.
              const SizedBox(width: 4),
            ],
            Expanded(
              child: subtitleBelow
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 20,
                              height: 26 / 20,
                            ),
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // The design's `text-label-sm`: 11px/500.
                            style: typography.body.xs2.copyWith(
                              fontSize: 11,
                              height: 14 / 11,
                              fontWeight: FontWeight.w500,
                              color: colors.mutedForeground,
                            ),
                          ),
                      ],
                    )
                  : Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            // The design's page title is `title-lg`: 20px/600
                            // (26 line). The 24px/bold read heavier than every
                            // mock of the downloads area.
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 20,
                              height: 26 / 20,
                            ),
                          ),
                        ),
                        ?countText,
                        ?subtitleText,
                      ],
                    ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Hit boxes for the downloads screens' icon buttons — the mobile touch
/// floor. The icon stays centered inside the box, so the control looks
/// exactly as the mock draws it while the tap target meets the minimum.
///
/// The constraint belongs on [FButtonStyle.iconContentStyle], NOT on
/// [FButtonStyle.contentStyle]: `FButton.icon` reads the ICON content style
/// and never the text one, so a delta on `contentStyle` was silently
/// dropped and every icon button rendered at forui's 32px `size: .sm` box.
FButtonStyleDelta downloadIconButtonStyle(FStyle style) =>
    FButtonStyleDelta.delta(
      iconContentStyle: FButtonIconContentStyleDelta.delta(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        padding: const EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
      ),
      // The design's icon buttons are rounded-lg (r8), not forui's r10.
      decoration: .delta([
        FVariantOperation.base(
          DecorationDelta.boxDelta(borderRadius: BorderRadius.circular(8)),
        ),
      ]),
    );

/// The page header's icon buttons (the hub's settings door): the design
/// draws the app-bar controls as 44px STADIUM hit boxes with a 20px
/// glyph — the app-bar shape, distinct from the in-card r8 squares.
FButtonStyleDelta downloadHeaderIconButtonStyle(FStyle style) =>
    FButtonStyleDelta.delta(
      iconContentStyle: FButtonIconContentStyleDelta.delta(
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        padding: const EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
      ),
      decoration: .delta([
        FVariantOperation.base(
          DecorationDelta.boxDelta(borderRadius: style.borderRadius.pill),
        ),
      ]),
    );

/// Text-button floor for the screens' inline actions ("Retry all", "Pause
/// all", "View all", "Select", "Go", "Switch source"): forui's `size: .sm`
/// already guarantees 40 logical height on touch, and this only re-states
/// the guarantee on the CONTENT box so a host that shrinks the button
/// (a squeezed row) cannot drop the action below the 40px action floor.
FButtonStyleDelta downloadTextButtonStyle(
  FStyle style, {
  double minHeight = 40,
  double horizontalPadding = 0,
}) => FButtonStyleDelta.delta(
  contentStyle: FButtonContentStyleDelta.delta(
    constraints: BoxConstraints(minHeight: minHeight),
    // The design's `px-3` (12px) around the label. Zero keeps
    // forui's own inset for the buttons that live inside a row
    // which already owns the gutter.
    padding: horizontalPadding == 0
        ? null
        : EdgeInsetsGeometryDelta.value(
            EdgeInsets.symmetric(horizontal: horizontalPadding),
          ),
  ),
);

/// The design's per-row action label: a bordered 36px-tall r8 box whose
/// label is 11px/500 — `First`, `Refresh link`, `Cancel` — sitting on the
/// row's title line. The ghost variant forui ships has no border and no
/// surface, so the action read as a bare word; the design draws a real
/// button. `danger` tints the label with the error role (the design's
/// Cancel) without swapping the surface.
FButtonStyleDelta downloadRowActionTextStyle(
  FStyle style, {
  required Color borderColor,
  double minHeight = 36,
}) => FButtonStyleDelta.delta(
  contentStyle: FButtonContentStyleDelta.delta(
    constraints: BoxConstraints(minHeight: minHeight),
    padding: const EdgeInsetsGeometryDelta.value(
      EdgeInsets.symmetric(horizontal: 12),
    ),
  ),
  decoration: .delta([
    FVariantOperation.base(
      DecorationDelta.boxDelta(
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
    ),
  ]),
);

/// Text-button floor for the batch action bar's dense row (Select / count /
/// Start / Remove on one line): the same 40px floor with tighter horizontal
/// padding so three actions plus the count fit a phone-width bar.
final kDownloadBarButtonStyle = FButtonStyleDelta.delta(
  contentStyle: FButtonContentStyleDelta.delta(
    constraints: const BoxConstraints(minHeight: 40),
    padding: const EdgeInsetsGeometryDelta.value(
      EdgeInsets.symmetric(horizontal: 2, vertical: 0),
    ),
    spacing: 4,
  ),
);

/// Text-button floor for a row's TRAILING ghost toggle (the summary row's
/// Collapse all): 40px floor, zero horizontal padding — the row's own
/// gutter padding owns the inset, so the label lands on the grid line
/// instead of inside the button's box.
final kDownloadBarTrailingStyle = FButtonStyleDelta.delta(
  contentStyle: FButtonContentStyleDelta.delta(
    // The design's trailing control is a 44px-tall touch target (the
    // mock's `h-11`), and the caption row's height IS that control's
    // height.
    constraints: const BoxConstraints(minHeight: 44),
    padding: const EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
  ),
);

/// Builds a LABEL whose width always fits the button's content box: the
/// text is wrapped in a tight Flexible so it ellipsises instead of
/// overflowing (forui's button-content Row is a fixed box — an unflexed
/// label wider than the box paints the overflow stripes; 'Show 10 more
/// (20 left)' did exactly that inside the pager's Expanded button).
FButtonContentBuilder downloadButtonLabel(String label) =>
    (context, style, textStyle, iconStyle, progressStyle, child) => Flexible(
      fit: FlexFit.loose,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );

/// The design's square format chip: r4, 1px outline, 11px/500 label — the
/// `MP4` / `HLS` mark the batch card's meta line carries.
class FormatBadge extends StatelessWidget {
  const FormatBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        label,
        style: context.theme.typography.body.xs2.copyWith(
          fontSize: 11,
          height: 14 / 11,
          fontWeight: FontWeight.w500,
          color: colors.mutedForeground,
        ),
      ),
    );
  }
}

/// The tile a download shows when it has no cover art of its own.
///
/// The backend's download row carries NO cover field (the Go entity stores
/// url / watchUrl / detailUrl / package / key / title / mediaType / category
/// / status / savePath / date / priority — and no image), so a saved series
/// has nothing to draw. Until the backend carries a cover, this placeholder
/// has to look DELIBERATE: a plain grey box with a letter reads as a broken
/// image, and a row of them reads as a page that failed to load.
///
/// The tile is therefore drawn as a poster-shaped gradient plate with the
/// series' initial, sized and weighted like the reference page's cover art.
/// When the backend does supply a cover, the row's [ImageWidget] draws it
/// instead and this never appears.
class DownloadCoverPlaceholder extends StatelessWidget {
  const DownloadCoverPlaceholder({
    super.key,
    required this.width,
    required this.height,
    required this.title,
  });

  final double width;
  final double height;
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final initial = title.isEmpty ? '?' : title.characters.first.toUpperCase();
    // The box: the placeholder RESERVES the cover's footprint (40x56,
    // 32x44 …) and paints the surface + hairline the design draws around
    // a cover. Without the box the placeholder collapsed to its text's
    // size — the row's cover column vanished and the list showed no
    // artwork at all.
    return Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.secondary,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: colors.border),
      ),
      child: Text(
        initial,
        style: context.theme.typography.body.xs.copyWith(
          color: colors.mutedForeground,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }
}

/// A cover SLOT: the artwork box every download row draws.
///
/// The placeholder (the surface, the hairline and the initial) sits UNDER
/// the network image, so the slot always shows artwork-shaped content:
/// before, while and after the load — a bare spinner left the column
/// reading as empty space, and the library/series lists looked like they
/// had no covers at all.
///
/// [url] empty → the placeholder alone.
class DownloadCover extends StatelessWidget {
  const DownloadCover({
    super.key,
    required this.url,
    required this.title,
    this.width = 40,
    this.height = 56,
    this.borderRadius = 4,
  });

  final String url;
  final String title;
  final double width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final placeholder = DownloadCoverPlaceholder(
      width: width,
      height: height,
      title: title,
    );
    if (url.isEmpty) return placeholder;
    return Stack(
      children: [
        placeholder,
        ImageWidget(
          imageUrl: url,
          width: width,
          height: height,
          borderRadius: borderRadius,
          errChild: placeholder,
        ),
      ],
    );
  }
}
