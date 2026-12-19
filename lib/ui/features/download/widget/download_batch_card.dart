import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart'
    show HubGripIcon;
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';
import 'package:miru_alpha/utils/theme/download_colors.dart';

/// One series' worth of queued work on the Full Queue screen: the batch is
/// the reorder, pause and remove unit, with its per-episode samples one tap
/// deeper.
///
/// The collapsed row has ONE height in every state: grip · cover · title
/// over one meta line · one state action · overflow. The whole tile is the
/// primary target (tap shows the items, long-press opens every action);
/// the state (issues, paused, downloading) rides in the meta line, never
/// as a badge that squeezes the title.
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
    this.onEnterSelect,
    this.queueBadgeCount,
    this.dragIndex,
  });

  final DownloadQueueBatch batch;
  final bool selectMode;
  final bool selected;

  /// Whether "Move to top" is offered: only for a WAITING batch that is not
  /// already the first waiting one. The view computes it — the card can't
  /// rank itself within the list.
  final bool canMoveTop;
  final VoidCallback onToggleExpanded;
  final VoidCallback onToggleSelected;
  final VoidCallback onMoveTop;
  final VoidCallback onTogglePaused;

  /// Start a waiting batch now — the slot frees up or the batch is queued
  /// as the next to run.
  final VoidCallback onStart;

  /// Re-queue every failed unit in this batch. A batch with issues shows it
  /// as the row's visible action.
  final VoidCallback onRetryBatch;
  final VoidCallback onRemoveBatch;
  final ValueChanged<DownloadQueueSample> onSwitchSource;
  final ValueChanged<DownloadQueueSample> onRemoveSample;

  /// Per-sample affordances: [First] jumps a queued unit to the front of
  /// its batch, [Refresh link] re-resolves an expired unit's URL, [Cancel]
  /// stops a downloading one. Null hides the button.
  final ValueChanged<DownloadQueueSample>? onPrioritizeSample;
  final ValueChanged<DownloadQueueSample>? onRefreshSample;
  final ValueChanged<DownloadQueueSample>? onCancelSample;

  /// The actions sheet's "Select": enters select mode with this batch
  /// picked (long-press-to-select). Null leaves the entry out.
  final VoidCallback? onEnterSelect;

  /// The batch's rank among the WAITING batches (1-based). Null when the
  /// batch holds a concurrency slot. Rank 1 reads "Up next" in the meta.
  final int? queueBadgeCount;

  /// The index this card holds in the owning ReorderableListView, or null
  /// when the list is not drag-enabled (select mode, where the checkbox
  /// column leads instead).
  final int? dragIndex;

  /// A batch at 100+ units stops being scannable as a flat list: the
  /// expanded sheet needs its range ladder.
  bool get _hasRanges => batch.count >= 100;

  bool get _slotted => batch.slotNumber != null;

  /// The row's one visible action, by state: Retry fixes a batch with
  /// issues, Pause/Resume drives a running one, Start begins a waiting one.
  ({IconData icon, String label, VoidCallback onPress, bool warn})
  _primaryAction() {
    if (batch.issues > 0) {
      return (
        icon: FLucideIcons.refreshCw,
        label: 'download.retry_batch'.i18n.fill({'title': batch.title}),
        onPress: onRetryBatch,
        warn: true,
      );
    }
    if (_slotted) {
      return (
        icon: batch.paused ? FLucideIcons.play : FLucideIcons.pause,
        label:
            (batch.paused
                    ? 'download.resume_batch'.i18n
                    : 'download.pause_batch'.i18n)
                .fill({'title': batch.title}),
        onPress: onTogglePaused,
        warn: batch.paused,
      );
    }
    return (
      icon: FLucideIcons.play,
      label: 'download.start_batch'.i18n.fill({'title': batch.title}),
      onPress: onStart,
      warn: false,
    );
  }

  void _showActions(BuildContext context) {
    showActionsSheet(
      context: context,
      title: batch.title,
      actions: [
        if (batch.issues > 0)
          SheetAction(
            label: 'common.retry'.i18n,
            icon: FLucideIcons.refreshCw,
            onPress: onRetryBatch,
          ),
        if (_slotted)
          SheetAction(
            label:
                (batch.paused
                        ? 'download.resume_batch'.i18n
                        : 'download.pause_batch'.i18n)
                    .fill({'title': batch.title}),
            icon: batch.paused ? FLucideIcons.play : FLucideIcons.pause,
            onPress: onTogglePaused,
          )
        else
          SheetAction(
            label: 'download.start'.i18n,
            icon: FLucideIcons.play,
            onPress: onStart,
          ),
        if (!_slotted && canMoveTop)
          SheetAction(
            label: 'download.move_to_top'.i18n.fill({'title': batch.title}),
            icon: FLucideIcons.chevronsUp,
            onPress: onMoveTop,
          ),
        if (batch.samples.isNotEmpty)
          SheetAction(
            label: batch.expanded
                ? 'download.hide_items'.i18n
                : 'download.show_items'.i18n,
            icon: batch.expanded
                ? FLucideIcons.chevronUp
                : FLucideIcons.chevronDown,
            onPress: onToggleExpanded,
          ),
        if (onEnterSelect != null)
          SheetAction(
            label: 'common.select'.i18n,
            icon: FLucideIcons.squareCheck,
            onPress: onEnterSelect!,
          ),
        SheetAction(
          label: 'download.remove_from_queue'.i18n.fill({'title': batch.title}),
          icon: FLucideIcons.trash2,
          onPress: onRemoveBatch,
          destructive: true,
        ),
      ],
    );
  }

  /// The meta line: an optional state phrase (coloured), then the size
  /// facts with their units ("2 eps · 1.2 GB"). The format joins only when
  /// there is no state phrase, so the line stays at three items.
  TextSpan _meta(BuildContext context) {
    final colors = context.theme.colors;
    final (String? state, Color? stateColor) = () {
      if (batch.issues > 0) {
        final cause = batch.samples
            .where((s) => s.failed && (s.errorText ?? '').isNotEmpty)
            .map((s) => s.errorText!)
            .firstOrNull;
        final count = batch.issues == 1
            ? 'download.batch_issues_one'.i18n
            : 'download.batch_issues'.i18n.fill({'count': '${batch.issues}'});
        return (
          '$count \u00b7 ${cause ?? 'download.link_expired'.i18n}',
          colors.download.warning,
        );
      }
      if (batch.paused) {
        return ('download.batch_paused'.i18n, colors.download.warning);
      }
      if (_slotted) return ('download.downloading'.i18n, colors.foreground);
      if (queueBadgeCount == 1) {
        return ('download.next_in_slot'.i18n, colors.foreground);
      }
      return (null, null);
    }();
    final facts = [
      _countLabel(batch),
      batch.sizeLabel.isEmpty ? formatBytes(batch.sizeBytes) : batch.sizeLabel,
      if (state == null && batch.formatLabel.isNotEmpty) batch.formatLabel,
    ].join(' \u00b7 ');
    return TextSpan(
      children: [
        if (state != null) ...[
          TextSpan(
            text: state,
            style: TextStyle(color: stateColor),
          ),
          const TextSpan(text: ' \u00b7 '),
        ],
        TextSpan(text: facts),
      ],
    );
  }

  /// The count with its unit word: episodes for video, chapters for manga
  /// and novels. Grouped digits ("1,000") so a four-digit batch reads right.
  static String _countLabel(DownloadQueueBatch batch) {
    final count = batch.count.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    if (batch.category.name == 'video') {
      return (batch.count == 1
              ? 'download.eps_short_one'
              : 'download.eps_short')
          .i18n
          .fill({'count': count});
    }
    return 'download.ch_short'.i18n.fill({'count': count});
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    final showSamples = batch.expanded;
    final primary = _primaryAction();

    // The leading column: the reorder grip (a 44px box — the one control
    // that cannot be a tap), or the checkbox in select mode.
    final Widget leading;
    if (selectMode) {
      leading = _BatchCheckbox(selected: selected, onToggle: onToggleSelected);
    } else if (dragIndex != null) {
      leading = Semantics(
        label: 'accessibility.reorder'.i18n,
        child: ReorderableDragStartListener(
          index: dragIndex!,
          // OPAQUE so the whole 44px box takes the pointer-down, not only
          // the painted dots.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(child: HubGripIcon(size: 20)),
            ),
          ),
        ),
      );
    } else {
      leading = const SizedBox(width: 12);
    }

    final header = Padding(
      // The grip's 44px box supplies the left inset; the overflow button's
      // box supplies the right one.
      padding: const EdgeInsets.fromLTRB(0, 12, 4, 12),
      child: Row(
        children: [
          leading,
          DownloadCover(
            url: batch.coverUrl,
            title: batch.title,
            width: 32,
            height: 44,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  batch.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.sm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.foreground,
                  ),
                ),
                const SizedBox(height: 2),
                Text.rich(
                  _meta(context),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.xs2.copyWith(
                    fontWeight: FontWeight.w400,
                    color: colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          // Select mode keeps the trailing column's footprint so the row
          // height and the title width never change with the mode.
          if (selectMode)
            const SizedBox(width: 96, height: 44)
          else ...[
            FButton.icon(
              variant: .ghost,
              style: downloadIconButtonStyle(context.theme.style),
              onPress: primary.onPress,
              semanticsLabel: primary.label,
              child: Icon(
                primary.icon,
                size: 18,
                color: primary.warn
                    ? colors.download.warning
                    : colors.foreground,
              ),
            ),
            const SizedBox(width: 8),
            FButton.icon(
              variant: .ghost,
              style: downloadIconButtonStyle(context.theme.style),
              onPress: () => _showActions(context),
              semanticsLabel: 'download.more_actions_for'.i18n.fill({
                'title': batch.title,
              }),
              child: Icon(
                FLucideIcons.ellipsisVertical,
                size: 18,
                color: colors.mutedForeground,
              ),
            ),
          ],
        ],
      ),
    );

    // The WHOLE header is the target: tap shows/hides the items (or picks
    // the row in select mode), long-press opens every action. FTappable for
    // forui's press feedback; no bounce, so a long list doesn't wobble.
    final tappableHeader = FTappable(
      style: .delta(motion: .delta(bounceTween: FTappableMotion.noBounceTween)),
      semanticsLabel: batch.title,
      selected: selectMode && selected,
      onPress: selectMode ? onToggleSelected : onToggleExpanded,
      onLongPress: selectMode ? null : () => _showActions(context),
      child: header,
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        tappableHeader,
        if (showSamples && batch.samples.isNotEmpty)
          // The inset detail: a tint step down from the card, no hairline.
          ColoredBox(
            color: colors.background,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    onPrioritizeSample: selectMode ? null : onPrioritizeSample,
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
                      onPrioritize: selectMode || onPrioritizeSample == null
                          ? null
                          : () => onPrioritizeSample!(sample),
                      onRefresh: selectMode || onRefreshSample == null
                          ? null
                          : () => onRefreshSample!(sample),
                      onCancel: selectMode || onCancelSample == null
                          ? null
                          : () => onCancelSample!(sample),
                    ),
                if (batch.count > batch.samples.length)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                    child: Text(
                      _footerLine(batch),
                      style: typography.body.xs2.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );

    return MiruCard(
      clipBehavior: Clip.antiAlias,
      // Selected rows carry the secondary surface, not just a tick.
      child: selectMode && selected
          ? ColoredBox(color: colors.secondary, child: body)
          : body,
    );
  }

  /// The line under the expanded rows.
  ///
  /// On a range batch it states what the shown window IS — the queue's own
  /// position within the batch. On a plain batch the plain count.
  static String _footerLine(DownloadQueueBatch batch) {
    final remaining = batch.count - batch.samples.length;
    if (batch.count >= 100) {
      final downloading = batch.downloadingCount;
      if (downloading > 0) {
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
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          // The range pills WRAP instead of scrolling sideways: a
          // horizontal scroller inside a vertical reorderable list fights
          // the page's own scroll. Same pill as the queue's tabs.
          child: Wrap(
            spacing: 8,
            children: [
              AppFilterPill(
                label: 'download.range_active'.i18n,
                selected: start.value == 1 && jumpText.value.isEmpty,
                onTap: () => selectRange(1),
              ),
              AppFilterPill(
                label: 'download.range_start'.i18n.fill({
                  'count': '${batch.count.clamp(1, _windowSize)}',
                }),
                selected: start.value == 1 && jumpText.value.isNotEmpty,
                onTap: () => selectRange(1),
              ),
              // [All ranges] opens the range picker sheet (the jump input
              // and the full ladder live there).
              AppFilterPill(
                label: 'download.range_all'.i18n,
                selected: false,
                icon: FLucideIcons.chevronDown,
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
        for (final entry in windowRows) ...[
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
                    '${widget.batch.title} \u00b7 ${'download.range_all'.i18n}',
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
                      label: range == 'Active'
                          ? 'download.range_active'.i18n
                          : range,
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
          fontWeight: FontWeight.w400,
        ),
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
  });

  final String label;
  final String semanticsLabel;
  final VoidCallback onPress;

  /// The design's "First" button carries a small play glyph before its
  /// label; the other row actions are label-only.
  final IconData? icon;
  final bool danger;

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
          minHeight: 44,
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
                    fontWeight: FontWeight.w400,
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
                                // The unit line is the nested row's
                                // title: body.xs (14), w600.
                                style: _isPlaceholder
                                    ? typography.body.xs.copyWith(
                                        color: colors.mutedForeground,
                                      )
                                    : typography.body.xs.copyWith(
                                        fontWeight: FontWeight.w600,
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
                                    ? typography.body.xs.copyWith(
                                        color: colors.mutedForeground,
                                      )
                                    : typography.body.xs.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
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
                        style: typography.body.xs2.copyWith(
                          fontWeight: FontWeight.w400,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                    if (downloading) ...[
                      const SizedBox(width: 8),
                      Text(
                        '${(sample.progress * 100).round()}%',
                        style: typography.body.xs2.copyWith(
                          fontWeight: FontWeight.w400,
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
                          style: typography.body.xs2.copyWith(
                            fontWeight: FontWeight.w400,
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
                          style: typography.body.xs2.copyWith(
                            fontWeight: FontWeight.w400,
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
                            style: typography.body.xs2.copyWith(
                              fontWeight: FontWeight.w400,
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
                          onPress: onSwitchSource,
                        ),
                        const SizedBox(width: 8),
                        _RowActionTextButton(
                          label: 'download.cancel'.i18n,
                          semanticsLabel: 'download.cancel_sample'.i18n.fill({
                            'title': sample.unit,
                          }),
                          danger: true,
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
                    style: typography.body.xs2.copyWith(
                      fontWeight: FontWeight.w400,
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
