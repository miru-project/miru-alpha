import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart'
    show HubGripIcon;
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';
import 'package:miru_alpha/utils/theme/download_colors.dart';

/// One series' worth of queued work on the Full Queue screen: the batch is
/// the reorder, pause and remove unit, with its per-episode samples one tap
/// deeper.
class DownloadBatchCard extends StatelessWidget {
  const DownloadBatchCard({
    super.key,
    required this.batch,
    required this.selectMode,
    required this.selected,
    required this.canMoveTop,
    required this.onToggleExpanded,
    required this.onToggleSelected,
    required this.onMoveTop,
    required this.onTogglePaused,
    required this.onStart,
    required this.onRetryBatch,
    required this.onRemoveBatch,
    required this.onSwitchSource,
    required this.onRemoveSample,
    this.onPrioritizeSample,
    this.onRefreshSample,
    this.onCancelSample,
    this.queueBadgeCount,
    this.dragIndex,
  });

  final DownloadQueueBatch batch;
  final bool selectMode;
  final bool selected;

  /// Whether the move-to-top affordance shows: only for a WAITING batch
  /// that is not already the first waiting one. The view computes it —
  /// the card can't rank itself within the list.
  final bool canMoveTop;
  final VoidCallback onToggleExpanded;
  final VoidCallback onToggleSelected;
  final VoidCallback onMoveTop;
  final VoidCallback onTogglePaused;

  /// Start a waiting batch now — the slot frees up or the batch is queued
  /// as the next to run. Only waiting batches show the affordance.
  final VoidCallback onStart;

  /// Re-queue every failed unit in this batch.
  ///
  /// A failed batch needs this: the pause/play control that every other
  /// batch has is meaningless on a batch whose links have expired, and it
  /// left the user with a global "Retry all" as the only way out.
  final VoidCallback onRetryBatch;
  final VoidCallback onRemoveBatch;
  final ValueChanged<DownloadQueueSample> onSwitchSource;
  final ValueChanged<DownloadQueueSample> onRemoveSample;

  /// The NEW design's per-row affordances, one per sample state:
  /// [First] jumps a queued unit to the front of its batch, [Refresh link]
  /// re-resolves an expired unit's URL, [Cancel] stops a downloading one.
  /// Null hides the button — a host whose backend lacks the RPC keeps the
  /// design's shape without a dead tap (the same honesty rule the
  /// switch-source sheet follows).
  final ValueChanged<DownloadQueueSample>? onPrioritizeSample;
  final ValueChanged<DownloadQueueSample>? onRefreshSample;
  final ValueChanged<DownloadQueueSample>? onCancelSample;

  /// The batch's queue position as the design prints it: the `#n` square
  /// badge in the card's leading slot. Null when the batch holds a
  /// concurrency slot instead (a slotted card leads with the slot arrow).
  final int? queueBadgeCount;

  /// The index this card holds in the owning ReorderableListView, or null
  /// when the list is not drag-enabled for this card (select mode, where
  /// the checkbox column leads instead). The card builds its OWN grab
  /// band from it: the leading column — grip, rank badge and cover — is
  /// one ReorderableDragStartListener, so the reorder starts anywhere
  /// along the tile's front edge, not only on the 16px grip dots.
  final int? dragIndex;

  /// The card's leading mark: a slotted batch's down-arrow in a 28px
  /// square (the design's \"holds a slot\" token), a waiting batch's queue
  /// rank `#n`, or a placeholder keeping the mark's slot so the cover
  /// column never shifts. Only ONE of the three ever shows.
  Widget _leadingMark(BuildContext context) {
    if (batch.slotNumber != null) {
      return SizedBox(
        width: 28,
        height: 28,
        child: Icon(
          FLucideIcons.arrowDown,
          size: 16,
          color: context.theme.colors.foreground,
        ),
      );
    }
    if (queueBadgeCount != null) {
      return SquareBadge(
        label: '#$queueBadgeCount',
        size: 28,
        variant: .secondary,
      );
    }
    return const SizedBox(width: 28);
  }

  /// A batch at 100+ units stops being scannable as a flat list: the
  /// expanded sheet needs its range ladder (and the jump input) so the
  /// user can land on episode 800 without scrolling a thousand rows.
  bool get _hasRanges => batch.count >= 100;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final showSamples = batch.expanded;
    return MiruCard(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The design's card row is `p-3` (12px on every side): the
          // leading badge sits 12px inside the card, the cover follows it
          // after an 8px gap, and the title follows the cover after
          // another 8px. The app's header had NO horizontal padding, so
          // its badge sat on the page gutter (16) and every element in
          // the row was 8-12px left of the mock's.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                // The tile's FRONT THUMB is the grab zone: the grip and
                // the leading mark ride inside ONE
                // ReorderableDragStartListener (the list runs with the
                // framework's default handles off), so the drag starts
                // anywhere along the tile's leading edge — pressing the
                // 16px dots alone is a target nobody finds. The cover
                // stays OUTSIDE the listener: its image widget carries
                // its own pan/scale recognizers, which would win the
                // gesture arena and the reorder would never start.
                // Select mode drops the listener and the checkbox column
                // leads instead: a drag while picking rows to delete is a
                // gesture the user did not ask for.
                if (dragIndex != null)
                  ReorderableDragStartListener(
                    index: dragIndex!,
                    // OPAQUE: the listener's own hit area defers to its
                    // children, so the band's gaps (the spacer between
                    // the grip and the mark, and the mark's own margins)
                    // delivered no pointer-down at all — a drag that
                    // started on one of them looked like a dead control.
                    // A GestureDetector with no callbacks adds no
                    // recognizer; it only makes the band's whole box a
                    // hit target.
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      // A THUMB-SIZED band (the row is 64 tall): the grip
                      // is 20px and the mark's 28px square follows, so the
                      // tile's front edge is the grab zone on a touch
                      // screen — not the 16px dots alone.
                      child: Row(
                        children: [
                          const HubGripIcon(size: 20),
                          const SizedBox(width: 8),
                          _leadingMark(context),
                        ],
                      ),
                    ),
                  )
                else ...[
                  if (selectMode)
                    _BatchCheckbox(
                      selected: selected,
                      onToggle: onToggleSelected,
                    ),
                  _leadingMark(context),
                ],
                // The design's `gap-2` (8px) between the leading slot,
                // the cover and the title.
                const SizedBox(width: 8),
                SizedBox(
                  width: 32,
                  height: 44,
                  child: _BatchCover(url: batch.coverUrl, title: batch.title),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: selectMode ? onToggleSelected : onToggleExpanded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                batch.title,
                                // ONE line at the design's title-lg scale
                                // (15px): the mock's queue rows keep the
                                // whole series name on one line and lean on
                                // the 390px width — two lines inflated every
                                // card and broke the row rhythm the design
                                // sets. The full name still ellipsises
                                // gracefully; the expanded rows below carry
                                // the detail.
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                // The design's `text-label-lg` is 14px with a
                                // 20px line box (its own type scale:
                                // label-lg 14/20, label-md 12/16,
                                // label-sm 11/14). The app's 15px read
                                // heavier than every mock of this area.
                                style: typography.body.sm.copyWith(
                                  fontSize: 14,
                                  height: 20 / 14,
                                  // The design's `text-label-lg` is
                                  // weight 500. The app inherited the
                                  // body's regular (400), and the title
                                  // rendered 12px narrower with 40% of
                                  // the mock's ink.
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            if (batch.issues > 0) ...[
                              const SizedBox(width: 6),
                              // The design's issue chip: a rounded-sm
                              // WARNING-TINTED box carrying the bare COUNT —
                              // `2 issues` on an amber wash (bg-warning/15,
                              // text-warning), never a pill and never the
                              // error red (the design reads expired links as
                              // recoverable, not fatal). The count alone is
                              // the design's contract: the REASON lives on
                              // the expanded rows and the hub's banner, so
                              // the collapsed row stays one quiet token.
                              Flexible(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: colors.download.warning.withAlpha(
                                      38,
                                    ), // 15% wash
                                    borderRadius:
                                        context.theme.style.borderRadius.xs2,
                                  ),
                                  child: Text(
                                    batch.issues == 1
                                        ? 'download.batch_issues_one'.i18n
                                        : 'download.batch_issues'.i18n.fill({
                                            'count': '${batch.issues}',
                                          }),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: typography.body.xs2.copyWith(
                                      fontSize: 11,
                                      height: 16 / 11,
                                      fontWeight: FontWeight.w500,
                                      color: colors.download.warning,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                            // A PAUSED batch needs its own badge. The play
                            // glyph on the right said "paused", but a glyph
                            // that far from the title is read last, and
                            // until then a paused batch looked exactly like
                            // a queued one — two states the user has to
                            // tell apart at a glance.
                            if (batch.paused && batch.issues == 0) ...[
                              const SizedBox(width: 6),
                              SmallBadge(
                                dense: true,
                                label: 'download.batch_paused'.i18n,
                              ),
                            ],
                          ],
                        ),
                        // The design's card stacks the title and the
                        // subtitle with a `gap-1` (4px) between the two
                        // BLOCKS, and the subtitle's own line box is
                        // 24px (the format chip's height) against the
                        // title's 20 -- so the visible gap is 4 + the
                        // 4px the chip's line box adds above the label.
                        // The app's 2px left the card 4px short of the
                        // mock's 76.
                        const SizedBox(height: 4),
                        // The subtitle takes ALL the row's slack (Expanded,
                        // not a loose Flexible): a loose flex child splits
                        // the slack with the badge's own width math and a
                        // 3px remnant overflowed the row on the 1000-ep
                        // fixture's long subtitle line.
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                // The design's card line is the bare
                                // "{count} · {size}" pair -- the source
                                // does NOT ride here (the format chip and
                                // the expanded rows carry it).
                                _subtitle(batch),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                // The design's `text-label-sm`: 11px on a
                                // 14px line. The app's body.xs rung is
                                // 14px on touch — a step too big for a
                                // figure the user only scans.
                                style: typography.body.xs.copyWith(
                                  fontSize: 11,
                                  height: 14 / 11,
                                  // The design's `text-label-sm` is
                                  // weight 500 (the mock's code font at
                                  // 500); the app inherited regular.
                                  fontWeight: FontWeight.w500,
                                  color: colors.mutedForeground,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // The design's format chip is the bordered
                            // SQUARE (FormatBadge — the same r4/1px/11-500
                            // token the slot cards and the queue rows wear),
                            // not the stadium SmallBadge pill: one chip
                            // species across the downloads area. The chip
                            // SHRINKS with the row (loose flex): a fixed
                            // badge + a zero-slack row overflowed by its
                            // own border, and a chip must never win a fight
                            // against the card's edge.
                            Flexible(
                              child: FormatBadge(label: batch.formatLabel),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (!selectMode) ...[
                  // The design's trailing control group is THREE buttons:
                  // [primary action] then [move-top (waiting only)] then
                  // [expand chevron].
                  //
                  // The design's trailing group is `gap-1` (4px) between
                  // its 44px buttons, not the 12px the app used: the mock
                  // packs the start / move-top / chevron trio together,
                  // and the 12px gap pushed the group's edge 8px past
                  // the card's padding.
                  //
                  // WAITING batch: Start, then Move-to-top (the design's
                  // arrow-up-to-line, only when the batch is not already
                  // the first waiting one), then the chevron.
                  const SizedBox(width: 4),
                  // The design's trailing group branches on ONE thing:
                  // whether the batch holds a concurrency SLOT. A waiting
                  // batch (failed or not) gets the START button — the
                  // mock draws the same play glyph on a card whose units
                  // have expired, because the card's own action is to
                  // (re)start the batch. The design has NO per-card retry
                  // glyph: a failed unit is recovered from its own row
                  // ("Refresh link" / "Switch source") or from the
                  // Issues tab's "Retry all" bar.
                  if (batch.slotNumber == null)
                    FButton.icon(
                      variant: .ghost,
                      size: .sm,
                      style: downloadIconButtonStyle(context.theme.style),
                      onPress: onStart,
                      semanticsLabel: 'download.start_batch'.i18n.fill({
                        'title': batch.title,
                      }),
                      child: Icon(
                        FLucideIcons.play,
                        size: 16,
                        color: colors.mutedForeground,
                      ),
                    )
                  else if (batch.slotNumber != null)
                    FButton.icon(
                      variant: .ghost,
                      size: .sm,
                      style: downloadIconButtonStyle(context.theme.style),
                      onPress: onTogglePaused,
                      semanticsLabel:
                          (batch.paused
                                  ? 'download.resume_batch'.i18n
                                  : 'download.pause_batch'.i18n)
                              .fill({'title': batch.title}),
                      // A paused batch's control takes the WARNING hue (the
                      // design's text-warning on the pause button): the
                      // theme extension's amber — a "wake this up" control
                      // that must be found, without claiming error red.
                      child: Icon(
                        batch.paused ? FLucideIcons.play : FLucideIcons.pause,
                        size: 16,
                        color: batch.paused
                            ? colors.download.warning
                            : colors.mutedForeground,
                      ),
                    ),
                  // The design's MOVE-TOP: waiting batches only, and only
                  // when this is not the first waiting one (the view
                  // computes [canMoveTop]).
                  if (batch.slotNumber == null && canMoveTop) ...[
                    const SizedBox(width: 4),
                    FButton.icon(
                      variant: .ghost,
                      size: .sm,
                      style: downloadIconButtonStyle(context.theme.style),
                      onPress: onMoveTop,
                      semanticsLabel: 'download.move_to_top'.i18n.fill({
                        'title': batch.title,
                      }),
                      child: Icon(
                        FLucideIcons.arrowUpToLine,
                        size: 16,
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                  // The design's EXPAND CHEVRON is a real button in the
                  // trailing group (chevron-down/up), not only the header
                  // tap — it keeps the affordance findable when the title
                  // ellipsises short of it.
                  //
                  // The design's group gap is 4px (`gap-1`), and the
                  // chevron itself is pulled 6px right (`-mr-1.5`) so
                  // the group's edge lands on the card's padding.
                  const SizedBox(width: 4),
                  FButton.icon(
                    variant: .ghost,
                    size: .sm,
                    style: downloadIconButtonStyle(context.theme.style),
                    onPress: onToggleExpanded,
                    semanticsLabel: 'download.details_for'.i18n.fill({
                      'title': batch.title,
                    }),
                    child: Icon(
                      showSamples
                          ? FLucideIcons.chevronUp
                          : FLucideIcons.chevronDown,
                      size: 16,
                      color: colors.mutedForeground,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (showSamples && batch.samples.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                color: colors.background,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: Column(
                children: [
                  if (_hasRanges)
                    _RangeNavigator(
                      batch: batch,
                      samples: batch.samples,
                      selectMode: selectMode,
                      // Select mode nulls the per-row destructive actions:
                      // with a checkbox column up, one mis-tap on an X must
                      // not cancel a queued unit.
                      onSwitchSource: selectMode ? (_) {} : onSwitchSource,
                      onRemoveSample: selectMode ? (_) {} : onRemoveSample,
                      onPrioritizeSample: selectMode
                          ? null
                          : onPrioritizeSample,
                      onRefreshSample: selectMode ? null : onRefreshSample,
                      onCancelSample: selectMode ? null : onCancelSample,
                    )
                  else
                    for (final sample in batch.samples)
                      _BatchSampleRow(
                        sample: sample,
                        parentExtLabel: batch.extLabel,
                        parentFormatLabel: batch.formatLabel,
                        selectMode: selectMode,
                        onSwitchSource: () {
                          if (selectMode) return;
                          onSwitchSource(sample);
                        },
                        onRemove: () {
                          if (selectMode) return;
                          onRemoveSample(sample);
                        },
                        onPrioritize: selectMode
                            ? null
                            : onPrioritizeSample == null
                            ? null
                            : () => onPrioritizeSample!(sample),
                        onRefresh: selectMode
                            ? null
                            : onRefreshSample == null
                            ? null
                            : () => onRefreshSample!(sample),
                        onCancel: selectMode
                            ? null
                            : onCancelSample == null
                            ? null
                            : () => onCancelSample!(sample),
                      ),
                  if (batch.count > batch.samples.length)
                    Padding(
                      // Vertical only: the footer's figures align to the same
                      // page-gutter column as the rows above.
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              _footerLine(batch),
                              // The design's `text-label-sm`: 11px on a
                              // 14px line, weight 500.
                              style: typography.body.xs.copyWith(
                                fontSize: 11,
                                height: 14 / 11,
                                fontWeight: FontWeight.w500,
                                color: colors.mutedForeground,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static String _subtitle(DownloadQueueBatch batch) {
    // The size carries ITS OWN unit: a manga batch's total is a page
    // count, so "240 B" would be wrong.
    final size = batch.sizeLabel.isEmpty
        ? formatBytes(batch.sizeBytes)
        : batch.sizeLabel;
    // The design's line is the bare pair — no unit word, no source
    // (the source rides the format chip). The count is TABULAR ("1,000"
    // for a four-digit batch), because the design's own code font groups
    // the digits and an ungrouped "1000" reads as a different number.
    final count = batch.count.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    return '$count \u00b7 $size';
  }

  /// The line under the expanded rows.
  ///
  /// On a range batch it states what the shown window IS — the queue's own
  /// position within the batch — because "+900 more" under a window that
  /// starts at episode 501 is a number the user cannot place. On a plain
  /// batch the plain count is what the mock's footer says.
  static String _footerLine(DownloadQueueBatch batch) {
    final remaining = batch.count - batch.samples.length;
    if (_hasRangesPrivate(batch)) {
      final downloading = batch.downloadingCount;
      if (downloading > 0) {
        // The mock's expanded-card footer for a SLOTTED batch reads
        // "1 downloading · 999 queued · Active" — the trailing word marks
        // the batch as occupying a concurrency slot right now.
        final base = 'download.one_downloading_rest_queued'.i18n.fill({
          'count': '${batch.count - downloading}',
        });
        return batch.slotNumber != null
            ? '$base · ${'download.slot_active'.i18n}'
            : base;
      }
      return 'download.items_queued_in_batch'.i18n.fill({
        'count': '${batch.count}',
      });
    }
    return 'download.more_in_batch'.i18n.fill({'count': '$remaining'});
  }

  static bool _hasRangesPrivate(DownloadQueueBatch batch) => batch.count >= 100;
}

/// The card's leading artwork: the series cover, the same poster the
/// slot cards and the offline library lead with — a bare "Slot 1"/"Slot 2"
/// badge named the slot and nothing else, while the cover says WHICH
/// series is running. Falls back to the title-initial placeholder, like
/// every other cover in the app.
class _BatchCover extends StatelessWidget {
  const _BatchCover({required this.url, required this.title});

  final String url;
  final String title;

  // The design's full-queue card cover is 32x44 (a 44-tall row inside a
  // 12-padded card); the slot card's cover is the larger 40x56 one.
  static const _width = 32.0;
  static const _height = 44.0;

  @override
  Widget build(BuildContext context) {
    // The cover SLOT: the placeholder under the network image, so the
    // artwork column never reads as empty space.
    return DownloadCover(
      url: url,
      title: title,
      width: _width,
      height: _height,
    );
  }
}

/// The range ladder + jump input the huge batches expand to.
///
/// A 1000-episode batch cannot be scrolled as a list: the window the user
/// can reach is chosen HERE (a range chip, or an exact episode), and the
/// sample rows below are that window. The chips and the input replace each
/// other: picking one clears the other, so the shown window always has
/// exactly one owner.
class _RangeNavigator extends HookWidget {
  const _RangeNavigator({
    required this.batch,
    required this.samples,
    required this.selectMode,
    required this.onSwitchSource,
    required this.onRemoveSample,
    this.onPrioritizeSample,
    this.onRefreshSample,
    this.onCancelSample,
  });

  final DownloadQueueBatch batch;
  final List<DownloadQueueSample> samples;

  /// Select mode disarms the per-row destructive actions the rows carry.
  final bool selectMode;
  final ValueChanged<DownloadQueueSample> onSwitchSource;
  final ValueChanged<DownloadQueueSample> onRemoveSample;

  /// The design's per-row affordances, passed through to every row the
  /// navigator renders (real samples and window placeholders alike).
  final ValueChanged<DownloadQueueSample>? onPrioritizeSample;
  final ValueChanged<DownloadQueueSample>? onRefreshSample;
  final ValueChanged<DownloadQueueSample>? onCancelSample;

  static const int _windowSize = 100;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final start = useState<int>(1);
    final jumpText = useState('');

    void selectRange(int newStart) {
      start.value = newStart;
      jumpText.value = '';
    }

    // The rows under the ladder are the batch's REAL samples — the design's
    // expanded card shows the actual in-flight/queued units (Ep 1004 at 65%,
    // the next two queued) plus the "1 downloading · 999 queued" footer, NOT
    // a wall of 100 synthetic placeholders. The old window displacement
    // rendered positions 1..100 as placeholders whenever the real samples'
    // ordinals sat outside the window (a 1000-ep batch whose slot is feeding
    // Ep 1004), which inflated the card a hundred rows tall and pushed the
    // real rows out of the viewport entirely. The ladder chips + jump input
    // remain the design's navigation affordances; [All ranges] opens the
    // full picker where a window view belongs.
    final windowRows = [
      for (final sample in samples) (position: sample.ordinal, sample: sample),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          // Vertical only: the ladder sits flush at the page gutter, the
          // same column the batch header and sample rows align to.
          //
          // The design's ladder band is 44px: the 28px chip row inside a
          // `py-2` (8px) band. The app padded the band three times (8
          // outer + 8 inner + 8 after), which made it 52px and pushed
          // every sample row 8px lower than the mock's.
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The NEW design's range ladder is a TWO-PART row: the fixed
              // [Active] + [Start (1–100)] chips left, and an [All ranges]
              // trigger right that opens the full-ladder sheet. The 28px
              // squared chip is the same token the status tabs wear — one
              // chip species.
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // The chip row SCROLLS horizontally (the design's own
                    // `overflow-x-auto`): on a narrow surface the three
                    // chips plus the trailing trigger can exceed the width,
                    // and a hard overflow is worse than a scrollable rail.
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _RangeChip(
                            label: 'download.range_active'.i18n,
                            selected:
                                start.value == 1 && jumpText.value.isEmpty,
                            onTap: () => selectRange(1),
                          ),
                          const SizedBox(width: 8),
                          _RangeChip(
                            label: 'download.range_start'.i18n.fill({
                              'count': '${batch.count.clamp(1, _windowSize)}',
                            }),
                            selected:
                                start.value == 1 && jumpText.value.isNotEmpty,
                            onTap: () => selectRange(1),
                          ),
                          const SizedBox(width: 8),
                          _RangeChip(
                            label: 'download.range_all'.i18n,
                            selected: false,
                            // The design's [All ranges] opens the RANGE
                            // PICKER sheet (the jump input and the full
                            // ladder live there, not inline on the card).
                            onTap: () => _openRangeSheet(
                              context,
                              batch: batch,
                              currentStart: start.value,
                              onPick: (picked) {
                                selectRange(picked.start);
                                jumpText.value = picked.episode;
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (final entry in windowRows) ...[
          Divider(
            height: 1,
            thickness: 0.5,
            color: colors.border.withValues(alpha: 0.6),
          ),
          _BatchSampleRow(
            sample: entry.sample,
            parentExtLabel: batch.extLabel,
            parentFormatLabel: batch.formatLabel,
            selectMode: selectMode,
            onSwitchSource: () {
              if (selectMode) return;
              onSwitchSource(entry.sample);
            },
            onRemove: () {
              if (selectMode) return;
              onRemoveSample(entry.sample);
            },
            onPrioritize: selectMode
                ? null
                : onPrioritizeSample == null
                ? null
                : () => onPrioritizeSample!(entry.sample),
            onRefresh: selectMode
                ? null
                : onRefreshSample == null
                ? null
                : () => onRefreshSample!(entry.sample),
            onCancel: selectMode
                ? null
                : onCancelSample == null
                ? null
                : () => onCancelSample!(entry.sample),
            position: entry.position,
          ),
        ],
      ],
    );
  }
}

/// The range-ladder chip — the same 28px squared token the Full Queue's
/// status tabs wear (forui `FButton` xs, filled secondary when selected).
/// The design draws `Active` / `Start (1–100)` / `All ranges` as one row of
/// these instead of a scrolling pill ladder.
/// What the range picker sheet hands back: the window's first episode
/// and the exact episode the user jumped to (empty when they only picked
/// a window).
class _RangePick {
  const _RangePick(this.start, this.episode);

  final int start;
  final String episode;
}

/// The design's RANGE PICKER sheet: the batch's whole ladder ("Active",
/// "1–100", "101–200", ...) as a two-column grid of bordered buttons,
/// plus the jump input ("Jump to Ep (1–1000)") and its "Go" button.
///
/// The design keeps this BEHIND the [All ranges] trigger — the card
/// itself shows only the three chips — so the card row stays one line
/// tall and a 1,000-episode batch does not push its own rows off the
/// screen.
Future<void> _openRangeSheet(
  BuildContext context, {
  required DownloadQueueBatch batch,
  required int currentStart,
  required void Function(_RangePick pick) onPick,
}) async {
  final pick = await showFSheet<_RangePick>(
    context: context,
    side: .btt,
    // A BOTTOM sheet's ratio caps the HEIGHT only, but forui applies it
    // to the width too — the media-type picker's note. Unconstraining
    // the width keeps the full-bleed sheet.
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: (context) =>
        _RangePickerSheet(batch: batch, currentStart: currentStart),
  );
  if (pick != null) onPick(pick);
}

class _RangePickerSheet extends StatefulWidget {
  const _RangePickerSheet({required this.batch, required this.currentStart});

  final DownloadQueueBatch batch;
  final int currentStart;

  @override
  State<_RangePickerSheet> createState() => _RangePickerSheetState();
}

class _RangePickerSheetState extends State<_RangePickerSheet> {
  final _controller = TextEditingController();
  static const _windowSize = 100;

  /// The design's ladder: "Active" first, then every 100-episode window
  /// the batch covers.
  List<String> get _ranges {
    final out = <String>['Active'];
    for (var start = 1; start <= widget.batch.count; start += _windowSize) {
      final end = (start + _windowSize - 1).clamp(1, widget.batch.count);
      out.add('$start\u2013$end');
    }
    return out;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _jump() {
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed == null) return;
    final clamped = parsed.clamp(1, widget.batch.count);
    final start = ((clamped - 1) ~/ _windowSize) * _windowSize + 1;
    Navigator.of(context).pop(_RangePick(start, '$clamped'));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final ranges = _ranges;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The design's handle: a 36x4 rounded bar centred above the
            // title row.
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${widget.batch.title} \u00b7 Ranges',
                    style: typography.body.sm.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                FButton.icon(
                  variant: .ghost,
                  size: .sm,
                  onPress: () => Navigator.of(context).pop(),
                  semanticsLabel: 'download.close_sheet'.i18n,
                  child: const Icon(FLucideIcons.x, size: 16),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // The design's ladder: a TWO-column grid of 44px bordered
            // buttons, scrollable so a 1,000-episode batch's eleven
            // windows fit.
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 288),
              child: SingleChildScrollView(
                child: GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 3.2,
                  ),
                  itemCount: ranges.length,
                  itemBuilder: (context, index) {
                    final range = ranges[index];
                    final active = range == 'Active'
                        ? widget.currentStart == 1
                        : range.startsWith('${widget.currentStart}\u2013') ||
                              range ==
                                  '${widget.currentStart}\u2013${(widget.currentStart + _windowSize - 1).clamp(1, widget.batch.count)}';
                    return _RangeSheetButton(
                      label: range,
                      active: active,
                      onTap: () => Navigator.of(context).pop(
                        _RangePick(
                          range == 'Active' ? 1 : widget.currentStart,
                          '',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),
            // The design's jump input: an episode number and a "Go"
            // button that lands the window on it.
            Row(
              children: [
                Expanded(
                  child: FTextField(
                    size: .sm,
                    hint: 'download.jump_to_episode'.i18n.fill({
                      'count': '${widget.batch.count}',
                    }),
                    keyboardType: TextInputType.number,
                    textInputAction: .go,
                    onSubmit: (_) => _jump(),
                    control: FTextFieldControl.lifted(
                      value: TextEditingValue(text: _controller.text),
                      onChange: (value) => _controller.text = value.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FButton(
                  variant: .secondary,
                  size: .sm,
                  style: downloadTextButtonStyle(context.theme.style),
                  mainAxisSize: .min,
                  onPress: _jump,
                  child: Text('download.jump_go'.i18n),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// The ladder sheet's own button: a 44px bordered box whose label is the
/// range ("1\u2013100"), in the PRIMARY tint when it is the active
/// window.
class _RangeSheetButton extends StatelessWidget {
  const _RangeSheetButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FButton(
      variant: .outline,
      size: .sm,
      style: FButtonStyleDelta.delta(
        contentStyle: FButtonContentStyleDelta.delta(
          constraints: const BoxConstraints(minHeight: 44),
        ),
        decoration: .delta([
          FVariantOperation.base(
            DecorationDelta.boxDelta(
              borderRadius: BorderRadius.circular(8),
              color: active ? colors.secondary : null,
              border: Border.all(
                color: active ? colors.primary : colors.border,
              ),
            ),
          ),
        ]),
      ),
      onPress: onTap,
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.theme.typography.body.xs2.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _RangeChip extends StatelessWidget {
  const _RangeChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FButton(
      variant: selected ? .secondary : .outline,
      size: .xs,
      style: FButtonStyleDelta.delta(
        contentStyle: FButtonContentStyleDelta.delta(
          // The design's range chip is a 28px-tall box (the mock's
          // `h-7`) with an 11px label — forui's xs button is 24 on
          // touch, and the ladder row's height is the chip's.
          constraints: const BoxConstraints(minHeight: 28),
          // The mock's `px-3` (12px) around the chip's label.
          padding: const EdgeInsetsGeometryDelta.value(
            EdgeInsets.symmetric(horizontal: 12),
          ),
        ),
      ),
      mainAxisSize: .min,
      onPress: onTap,
      child: DefaultTextStyle.merge(
        style: TextStyle(
          fontSize: 11,
          height: 14 / 11,
          // The design's range chip is weight 500 in BOTH states -- the
          // mock's selected chip is tinted, not bolder.
          fontWeight: FontWeight.w500,
          color: selected
              ? context.theme.colors.foreground
              : context.theme.colors.mutedForeground,
        ),
        child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

class _BatchCheckbox extends StatelessWidget {
  const _BatchCheckbox({required this.selected, required this.onToggle});

  final bool selected;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Center(
        child: FCheckbox(
          value: selected,
          semanticsLabel: 'common.select'.i18n,
          onChange: (_) => onToggle(),
        ),
      ),
    );
  }
}

/// The sample row's per-row icon affordance: the design's 44px ghost icon
/// button (16px glyph, muted foreground) — the same token the batch
/// header's trailing group uses, so one button species serves both levels.
class _RowActionTextButton extends StatelessWidget {
  const _RowActionTextButton({
    required this.label,
    required this.semanticsLabel,
    required this.onPress,
    this.icon,
    this.danger = false,
    this.height = 44,
  });

  final String label;
  final String semanticsLabel;
  final VoidCallback onPress;

  /// The design's "First" button carries a small play glyph before its
  /// label; the other row actions are label-only.
  final IconData? icon;
  final bool danger;

  /// The control's height, from the design: 44px for the row's
  /// right-column action (the mock's `h-11`), 36px for the live row's
  /// recovery pair (the mock's `h-9`). The right-column action SETS the
  /// queued row's height -- a 36px button made the row 8px shorter than
  /// the mock's.
  final double height;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      // A BOUNDED box: the button sits at the end of the row's title
      // line, where a Row hands its non-flex children UNBOUNDED width.
      // forui's button content is itself a Row, and a flex child inside
      // an unbounded Row is a layout error ("children have non-zero flex
      // but incoming width constraints are unbounded").
      // The design's row action is a 68px box for "First" (the mock's
      // `h-11 px-3` + a 14px glyph + a 4px gap + the 24px label).
      //
      // The button sizes to its CONTENT, so the box is the widest the
      // design ever draws ("Refresh link" is 104) and the ConstrainedBox
      // only bounds it — it must not become the width, or the button
      // swallowed 25px of the row.
      constraints: const BoxConstraints(maxWidth: 104),
      child: FButton(
        variant: .ghost,
        size: .sm,
        // The button takes its own content's width (the mock's `px-3`
        // box), not the width the row offers it.
        mainAxisSize: .min,
        style: downloadRowActionTextStyle(
          context.theme.style,
          borderColor: danger
              ? context.theme.colors.error.withAlpha(60)
              : context.theme.colors.border,
          minHeight: height,
        ),
        onPress: onPress,
        semanticsLabel: semanticsLabel,
        // The builder form: the label is wrapped in a tight Flexible so
        // it ellipsises inside the button's content box instead of
        // overflowing it.
        builder: (context, style, textStyle, iconStyle, progressStyle, child) =>
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 14,
                    color: danger
                        ? context.theme.colors.error
                        : context.theme.colors.foreground,
                  ),
                  const SizedBox(width: 4),
                ],
                // NO flex child here: forui hands the button's content an
                // unbounded width, and a Flexible inside an unbounded Row
                // is a layout error ("children have non-zero flex but
                // incoming width constraints are unbounded"). The labels
                // are short ("First", "Refresh link"), so the row simply
                // takes their natural width.
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.theme.typography.body.xs2.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: danger
                        ? context.theme.colors.error
                        : context.theme.colors.foreground,
                  ),
                ),
              ],
            ),
      ),
    );
  }
}

class _BatchSampleRow extends StatelessWidget {
  const _BatchSampleRow({
    required this.sample,
    required this.parentExtLabel,
    required this.parentFormatLabel,
    required this.selectMode,
    required this.onSwitchSource,
    required this.onRemove,
    this.position,
    this.onPrioritize,
    this.onRefresh,
    this.onCancel,
  });

  final DownloadQueueSample sample;

  /// Select mode disarms this row's destructive actions — the header hides
  /// its own buttons in select mode, and a checkbox column with live X
  /// buttons underneath is one mis-tap from cancelling the wrong unit.
  final bool selectMode;

  /// The row's 1-based position inside the batch's window, when the row
  /// was placed by position (the range ladder) rather than by a real
  /// sample's own ordinal. A queue rank the user can cross-check against
  /// the chips they tapped; null keeps the row without a rank.
  final int? position;

  /// The batch's own source and format. A child whose pair matches drops
  /// them from its line — the header already says them.
  final String parentExtLabel;
  final String parentFormatLabel;

  final VoidCallback onSwitchSource;
  final VoidCallback onRemove;

  /// The NEW design's per-row affordances, keyed to the row's state:
  /// [onPrioritize] ("First") on a queued row, [onRefresh] ("Refresh link")
  /// on a failed row, [onCancel] ("Cancel") on a downloading row. Null
  /// hides the button — the host decides which RPCs exist.
  final VoidCallback? onPrioritize;
  final VoidCallback? onRefresh;
  final VoidCallback? onCancel;

  /// The design's row source line: "Miruro \u00b7 HLS \u00b7 1080p".
  ///
  /// It shows even when the unit matches its parent -- the card header's
  /// chip names the BATCH's format, while this line names the UNIT's own
  /// source, and the design prints both.
  String get _sourceLine => '${sample.extLabel} \u00b7 ${sample.formatLabel}';

  /// Whether this row is a range-window PLACEHOLDER (`window-N`), not a
  /// real sample the backend knows. A placeholder's only content is its
  /// unit and the word "Queued" — a whole second line for one word made a
  /// 100-row window twice as tall as it needed to be, and visually
  /// flattened placeholders and live rows into one rhythm.
  bool get _isPlaceholder => sample.id.startsWith('window-');

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final failed = sample.failed;
    final downloading = sample.state == DownloadQueueSampleState.downloading;
    final converting = sample.state == DownloadQueueSampleState.converting;
    final sizeLabel = sample.sizeLabel.isEmpty
        ? formatBytes(sample.sizeBytes)
        : sample.sizeLabel;
    // A size the widget can VOUCH for: a non-empty label the sample carried
    // itself, or a real byte figure. The em-dash fallback is an unknown,
    // not a value, and must not be printed as one.
    final hasSize =
        (sample.sizeLabel.isNotEmpty && sample.sizeLabel != '\u2014') ||
        sample.sizeBytes > 0;
    // A QUEUED row with nothing else to say — no title, no vouched size —
    // folds its state word inline ('Ep 1005 \u00b7 Queued'), the same
    // one-line shape the range placeholders beside it use.
    final inlineQueued =
        !downloading &&
        !failed &&
        sample.title.isEmpty &&
        !hasSize &&
        (sample.errorText ?? '').isEmpty;
    final compact = _isPlaceholder || inlineQueued;

    // The design's row: a LEFT column (the unit line, then the state or
    // progress figures) and a RIGHT column holding the row's ONE action —
    // the "First" button for a queued unit, the "Refresh link" button for
    // a failed one. The action is NOT on the title line: the mock puts it
    // in its own trailing column, and a title-line action ate the title's
    // width.
    return Padding(
      // Horizontal: 12 on both sides (the design's px-3). Vertical: 8
      // (the design's py-2).
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // The TITLE line: the unit (with the episode title when the
                // sample carries one) on the left, the source pair in the
                // middle, the percent on the right.
                Row(
                  children: [
                    Flexible(
                      flex: 6,
                      child: () {
                        final stateWord = compact
                            ? 'download.queued_waiting'.i18n
                            : converting
                            ? 'download.status.converting'.i18n
                            : null;
                        // A PLAIN Text when there is no state word: a
                        // Text.rich's data is null, which find.text()
                        // cannot match.
                        // The design's title span is the unit AND the
                        // episode title in ONE string ("Ep 1004 \u00b7 A
                        // Gathering of New Powers") — the mock renders it
                        // as a single span, so the app prints one too.
                        final titleText = sample.title.isEmpty
                            ? sample.unit
                            : '${sample.unit} \u00b7 ${sample.title}';
                        return stateWord == null
                            ? Text(
                                titleText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                // The design's `text-label-md` is 12px on
                                // a 16px line, and its line box is the
                                // row's own outer measure — the Flutter
                                // side has to carry the height, or the
                                // row is two steps shorter than the mock.
                                style: _isPlaceholder
                                    ? typography.body.sm.copyWith(
                                        color: colors.mutedForeground,
                                        fontSize: 12,
                                        height: 16 / 12,
                                        // The design's `text-label-md` is
                                        // weight 500.
                                        fontWeight: FontWeight.w500,
                                      )
                                    : typography.body.sm.copyWith(
                                        fontSize: 12,
                                        height: 16 / 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                              )
                            : Text.rich(
                                TextSpan(
                                  children: [
                                    TextSpan(text: sample.unit),
                                    TextSpan(
                                      text: ' \u00b7 $stateWord',
                                      style: TextStyle(
                                        color: colors.mutedForeground,
                                      ),
                                    ),
                                  ],
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _isPlaceholder
                                    ? typography.body.sm.copyWith(
                                        color: colors.mutedForeground,
                                      )
                                    : typography.body.sm,
                              );
                      }(),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      flex: 2,
                      child: Text(
                        _sourceLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.xs.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 14 / 11,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                    if (downloading) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${(sample.progress * 100).round()}%',
                        style: typography.body.xs.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
                if (downloading) ...[
                  // The design's live row: the title line, then the bar
                  // 4px under it (`mt-1`), then the byte line 4px under
                  // the bar. The app's 8px of air put the bar 4px too
                  // low and pushed the whole row's tail down with it.
                  const SizedBox(height: 4),
                  FDeterminateProgress(value: sample.progress),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          sample.transferLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.xs.copyWith(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            height: 14 / 11,
                            color: colors.mutedForeground,
                          ),
                        ),
                      ),
                      if (sample.rateLabel.isNotEmpty) ...[
                        const SizedBox(width: 12),
                        Text(
                          sample.rateLabel,
                          // The design's `text-label-sm`: 11px on a 14px
                          // line, weight 500. The app made the speed a
                          // 16px headline — the mock's rate is the same
                          // size as its other figures.
                          style: typography.body.xs.copyWith(
                            fontSize: 11,
                            height: 14 / 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                  // The design's FOURTH line for a live row: the
                  // transfer's own detail ("112/172 segs \u00b7 2x") on
                  // the left and the recovery pair ("Switch source" /
                  // "Cancel") on the right. The byte line
                  // ("248 / 384 MB \u00b7 44s left") is the line ABOVE
                  // this one, with the rate.
                  if (!selectMode && onCancel != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sample.transferDetail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typography.body.xs.copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              height: 14 / 11,
                              color: colors.mutedForeground,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        _RowActionTextButton(
                          label: 'download.switch_source'.i18n,
                          semanticsLabel: 'download.switch_source'.i18n,
                          // The mock's live-row recovery pair is `h-9`
                          // (36px), not the right-column action's 44.
                          height: 36,
                          onPress: onSwitchSource,
                        ),
                        const SizedBox(width: 8),
                        _RowActionTextButton(
                          label: 'download.cancel'.i18n,
                          semanticsLabel: 'download.cancel_sample'.i18n.fill({
                            'title': sample.unit,
                          }),
                          danger: true,
                          height: 36,
                          onPress: onCancel!,
                        ),
                      ],
                    ),
                  ],
                ] else if (!compact) ...[
                  const SizedBox(height: 2),
                  Text(
                    failed
                        ? (sample.errorText ?? '').isEmpty
                              ? sizeLabel
                              : '${sample.errorText} \u00b7 $sizeLabel'
                        : hasSize
                        ? 'download.waiting'.i18n.fill({'size': sizeLabel})
                        : 'download.queued_waiting'.i18n,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.xs.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      height: 14 / 11,
                      color: failed ? colors.error : colors.mutedForeground,
                    ),
                  ),
                ],
                // The action line belongs to FAILED rows only.
                if (failed && !selectMode) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      SizedBox(
                        width: 144,
                        child: FButton(
                          variant: .outline,
                          size: .sm,
                          style: downloadTextButtonStyle(context.theme.style),
                          mainAxisSize: .min,
                          onPress: onSwitchSource,
                          builder:
                              (
                                context,
                                style,
                                textStyle,
                                iconStyle,
                                progressStyle,
                                child,
                              ) => Flexible(
                                fit: FlexFit.tight,
                                child: Text(
                                  'download.switch_source'.i18n,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      FButton.icon(
                        variant: .ghost,
                        size: .sm,
                        style: downloadIconButtonStyle(context.theme.style),
                        onPress: onRemove,
                        semanticsLabel: 'download.remove_from_queue'.i18n.fill({
                          'title': sample.unit,
                        }),
                        child: Icon(
                          FLucideIcons.x,
                          size: 16,
                          color: colors.mutedForeground,
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ],
              ],
            ),
          ),
          // The RIGHT column: the row's ONE action, exactly as the design
          // draws it (a bordered 44px box with the action's label, or the
          // play glyph + "First" pair).
          if (selectMode)
            const SizedBox.shrink()
          else if (!downloading && !failed && onPrioritize != null)
            _RowActionTextButton(
              label: 'download.first_in_batch'.i18n,
              semanticsLabel: 'download.prioritize_sample'.i18n.fill({
                'title': sample.unit,
              }),
              icon: FLucideIcons.play,
              onPress: onPrioritize!,
            )
          else if (failed && onRefresh != null)
            _RowActionTextButton(
              label: 'download.refresh_link'.i18n,
              semanticsLabel: 'download.refresh_link'.i18n.fill({
                'title': sample.unit,
              }),
              onPress: onRefresh!,
            ),
        ],
      ),
    );
  }
}
