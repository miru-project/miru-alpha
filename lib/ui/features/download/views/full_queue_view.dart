import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/downloads_spacing.dart';
import 'package:miru_alpha/ui/features/download/widget/download_batch_card.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/ui/features/download/widget/start_slot_sheet.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/download_colors.dart';

/// Status facet the Full Queue tabs filter on.
enum QueueTab { all, queued, attention }

/// Every queued unit across every batch — the drill-down behind the hub's
/// Up Next preview, grouped by series so 100+ episodes stay navigable.
///
/// Pure presentation: mutations leave through callbacks.
class FullQueueView extends HookConsumerWidget {
  const FullQueueView({
    super.key,
    required this.batches,
    required this.onToggleExpanded,
    required this.onMoveTop,
    required this.onTogglePaused,
    required this.onRetryBatch,
    required this.onRemoveBatches,
    required this.onRestoreBatches,
    required this.onSwitchSource,
    required this.onRemoveSample,
    required this.onRestoreSamples,
    required this.onRetryAll,
    required this.onStartBatches,
    required this.onReorderBatches,
    this.onReorderStart,
    this.onReorderEnd,
    this.onPrioritizeSample,
    this.onRefreshSample,
    this.onCancelSample,
    this.initialTab = QueueTab.all,
    this.initialScrollTo,
    this.guardrailSummary,
    this.freeSpaceText,
    this.guardrailNeededText,
    this.slotCapacity = 2,
  });

  final List<DownloadQueueBatch> batches;

  /// e.g. `Wi-Fi only · ~28.4 GB queued`.
  final ValueChanged<String> onToggleExpanded;
  final ValueChanged<String> onMoveTop;
  final ValueChanged<String> onTogglePaused;

  /// Re-queue every failed unit in a batch.
  final ValueChanged<String> onRetryBatch;

  /// Batch-level removals (select mode), with undo.
  final ValueChanged<List<String>> onRemoveBatches;
  final ValueChanged<List<DownloadQueueBatch>> onRestoreBatches;

  /// Sample-level: switch a failed unit to another extension, or drop it.
  final void Function(String batchId, DownloadQueueSample sample)
  onSwitchSource;
  final void Function(String batchId, DownloadQueueSample sample)
  onRemoveSample;
  final void Function(List<({String batchId, DownloadQueueSample sample})>)
  onRestoreSamples;
  final VoidCallback onRetryAll;

  /// The NEW design's per-row affordances, one per sample state:
  /// [onPrioritizeSample] ("First" — jump a queued unit to the front of
  /// its batch), [onRefreshSample] ("Refresh link" — re-resolve a failed
  /// unit's expired URL), [onCancelSample] (stop a downloading unit).
  /// Null hides the button: a host whose backend lacks the RPC keeps the
  /// design's shape without a dead tap. They ride the same (batchId,
  /// sample) pair the switch-source and remove callbacks do.
  final void Function(String batchId, DownloadQueueSample sample)?
  onPrioritizeSample;
  final void Function(String batchId, DownloadQueueSample sample)?
  onRefreshSample;
  final void Function(String batchId, DownloadQueueSample sample)?
  onCancelSample;

  /// Start the given (waiting) batches: the host starts as many as fit the
  /// free slots and queues the rest as next-in-line. [displaceBatchId] is
  /// set when the user picked a slot to swap out in the busy-slots sheet —
  /// the host pauses that batch and starts the selection in its place.
  final void Function(List<String> ids, {String? displaceBatchId})
  onStartBatches;

  /// Puts the visible batches in a new order: the ids the list now shows,
  /// top to bottom. The drag reorder hands this over after each drop (the
  /// list's own newIndex is already adjusted for the removed card, so the
  /// view re-derives the id order and the host flattens it to the
  /// backend's task order). The host nulls the grip in select mode.
  final ValueChanged<List<String>> onReorderBatches;

  /// Drag lifecycle: the host freezes stream updates while a drag runs, so
  /// a progress tick cannot rebuild the list out from under the gesture.
  final VoidCallback? onReorderStart;
  final VoidCallback? onReorderEnd;

  /// How many downloads may run at once — the denominator for "N slots busy"
  /// in the start sheet and the number of free slots the start flow fills.
  final int slotCapacity;

  /// The tab the screen opens on.
  ///
  /// The hub's attention banner deep-links here with
  /// `QueueTab.attention`, so the user lands on the failed downloads the
  /// banner is talking about instead of on the queue's default "All" tab
  /// and having to find them.
  final QueueTab initialTab;

  /// The batch the queue should open positioned at (read from the route's
  /// `?scrollTo=` parameter) — the hub's slot-card backlog figure
  /// deep-links here, so "12 queued" lands the user on the series they were
  /// looking at instead of at the top of the list. Null opens at the top,
  /// the plain route.
  final String? initialScrollTo;

  /// The network-constraint readout the guardrail strip shows
  /// (`Wi-Fi only · 1,096 queued`). Null hides the strip — a host that has
  /// no hub above it to borrow the readout from shows nothing rather than
  /// an empty box.
  final String? guardrailSummary;

  /// The device's remaining space (`42.1 GB free`). Null shows nothing in
  /// the strip's trailing slot.
  final String? freeSpaceText;

  /// The design's `~X needed` figure for the guardrail's trailing readout
  /// (`~408.3 GB needed · 42.1 GB free`). Null drops the needed half.
  final String? guardrailNeededText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = useState(initialTab);
    final query = useState('');
    // The design's media-type filter: a facet over the batches' own media
    // type, All first. It rides the same filtered pipeline as the tabs and
    // the search: the counts on the picker's rows are the design's own.
    final mediaType = useState(_QueueMediaType.all);
    final selectMode = useState(false);
    final selected = useState(<String>{});
    // The All tab renders the list eight batches at a time; a queue of
    // 28 series is not a flat list anyone scrolls blind. Searching or the
    // attention tab lifts the cap — a filtered list has no hidden tail.
    final visibleLimit = useState(8);
    // Deep-link anchor for `?scrollTo=<batchId>`: the render cap is lifted
    // below so the target batch is always laid out, and a one-shot
    // post-frame callback lands the viewport on it once it is mounted.
    final anchorKey = useMemoized(GlobalKey.new, const []);
    final scrolledToInitial = useRef(false);
    // The expanded batches are the VIEW's own state, not the adapter's: the
    // batch list is rebuilt from the active tasks on every provider tick, so
    // an expanded flag carried on the model would collapse the batch the
    // user is reading the moment a progress update lands.
    //
    // It is SEEDED from the batches' own `expanded` flags, so a caller that
    // ships a batch already open (the first render of a restored queue, a
    // test fixture) shows it open. The seed only applies once: the view's
    // own state takes over from the first tap.
    final expanded = useState(<String>{
      for (final b in batches)
        if (b.expanded) b.id,
    });

    final total = batches.fold<int>(0, (sum, b) => sum + b.count);
    final queued = batches.fold<int>(0, (sum, b) => sum + b.queuedCount);
    final attention = batches.fold<int>(0, (sum, b) => sum + b.issues);
    final slotted = [
      for (final b in batches)
        if (b.slotNumber != null) b,
    ];

    // The types PRESENT in the queue: the design's picker counts what it
    // offers, and an absent type's row is a filter that can only produce
    // an empty list. `All` always leads.
    final shownTypes = [
      _QueueMediaType.all,
      for (final type in _QueueMediaType.values)
        if (type != _QueueMediaType.all &&
            batches.any((b) => _batchHasType(b, type)))
          type,
    ];

    List<DownloadQueueBatch> visible = batches.where((b) {
      final tabOk = switch (tab.value) {
        QueueTab.attention => b.issues > 0,
        QueueTab.queued => b.queuedCount > 0,
        QueueTab.all => true,
      };
      final typeOk = _batchHasType(b, mediaType.value);
      final q = query.value.trim().toLowerCase();
      final queryOk =
          q.isEmpty ||
          b.title.toLowerCase().contains(q) ||
          b.extLabel.toLowerCase().contains(q) ||
          b.samples.any(
            (s) =>
                s.unit.toLowerCase().contains(q) ||
                s.title.toLowerCase().contains(q) ||
                s.extLabel.toLowerCase().contains(q),
          );
      return tabOk && typeOk && queryOk;
    }).toList();

    // The card reads `batch.expanded`, so the flag is stamped onto the copy
    // the card sees — the batch model itself stays the adapter's.
    visible = [
      for (final b in visible)
        b.copyWith(expanded: expanded.value.contains(b.id)),
    ];

    final filtering =
        query.value.trim().isNotEmpty || tab.value == QueueTab.attention;
    // Deep-link: lift the cap past the target so the anchor exists in the
    // tree even when the user has never scrolled there.
    final anchorIndex = initialScrollTo == null
        ? -1
        : visible.indexWhere((b) => b.id == initialScrollTo);
    var renderLimit = filtering ? visible.length : visibleLimit.value;
    if (anchorIndex >= 0) {
      renderLimit = renderLimit > anchorIndex + 1
          ? renderLimit
          : anchorIndex + 1;
    }
    final capped = filtering ? visible : visible.take(renderLimit).toList();
    final hiddenCount = visible.length - capped.length;

    // Ranks are assigned over the WHOLE filtered list, so capping the
    // render at [visibleLimit] never renumbers the rows below the fold —
    // the first waiting batch forfeits move-to-top; the rest may jump.
    final waitingRank = <String, int>{};
    var rank = 0;
    for (final b in visible) {
      if (b.slotNumber == null) waitingRank[b.id] = ++rank;
    }

    // A batch is startable when it is waiting for a slot. Slotted and
    // failed batches are not — the slot ones are already running, the
    // failed ones need a retry, not a second start.
    bool isWaiting(DownloadQueueBatch b) => b.slotNumber == null;
    final selectedWaiting = batches
        .where((b) => selected.value.contains(b.id) && isWaiting(b))
        .toList(growable: false);

    void startBatches(List<String> ids) {
      final waiting = [
        for (final b in batches)
          if (ids.contains(b.id) && b.slotNumber == null) b.id,
      ];
      if (waiting.isEmpty) return;
      final first = batches.firstWhere((b) => b.id == waiting.first);
      showStartSlotSheet(
        context,
        occupants: slotted,
        targetTitle: first.title,
        slotCapacity: slotCapacity,
        onSwapSlot: (displaceBatchId) =>
            onStartBatches(waiting, displaceBatchId: displaceBatchId),
        onQueueNext: () => onStartBatches(waiting),
      );
    }

    void removeSelected() {
      final removed = visible
          .where((b) => selected.value.contains(b.id))
          .toList(growable: false);
      onRemoveBatches(removed.map((b) => b.id).toList());
      showUndoToast(
        title: 'download.undo_removed_batches'.i18n.fill({
          'count': '${removed.length}',
        }),
        icon: FLucideIcons.trash2,
        onUndo: () => onRestoreBatches(removed),
      );
      selected.value = <String>{};
      selectMode.value = false;
    }

    // Deep-link: once the target row is mounted, put the viewport on it —
    // one shot. The cap lift above guarantees it renders; the rebuilds that
    // follow (provider ticks) see `scrolledToInitial` already true and do
    // nothing.
    if (initialScrollTo != null && initialScrollTo!.isEmpty) {
      // An empty deep-link carries no target; don't burn the one shot.
      scrolledToInitial.value = true;
    }
    if (!scrolledToInitial.value && anchorIndex >= 0) {
      scrolledToInitial.value = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = anchorKey.currentContext;
        if (ctx != null && ctx.mounted) {
          Scrollable.ensureVisible(
            ctx,
            alignment: 0.15,
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeOutCubic,
          );
        }
      });
    }

    return Stack(
      children: [
        MiruScaffold.mobile(
          childPad: false,
          sliverHeaders: [
            StaticSliverHeaderDelegate(
              maxExtent: 56,
              minExtent: 56,
              child: DownloadsScreenHeader(
                title: 'download.full_queue'.i18n,
                count: _tabular(total),
                // The design's header line reads "28 series · 1,456 items"
                // -- the SERIES count is the scan target (how many shows
                // are queued), the item count is the depth.
                subtitle: 'download.series_items_summary'.i18n.fill({
                  'series': '${batches.length}',
                  'items': _tabular(total),
                }),
                // The design stacks the summary UNDER the page title.
                subtitleBelow: true,
                trailing: FButton(
                  // The mock draws this bordered — a MODE entry point the
                  // user must be able to FIND from a still list, unlike the
                  // hub's per-section trailing actions. An outline box is
                  // forui's own secondary-weight entry surface.
                  variant: .outline,
                  size: .sm,
                  // The design's control is a 44px-tall box (the mock's
                  // `h-11 px-3`) whose LABEL starts at the box's left
                  // edge in the mock's own dump (its content box, not
                  // the painted box). forui's sm button is 40 tall with
                  // its own 10px inset, so the label landed 10px right
                  // and 4px low.
                  style: downloadTextButtonStyle(
                    context.theme.style,
                    minHeight: 44,
                    horizontalPadding: 12,
                  ),
                  mainAxisSize: .min,
                  onPress: () {
                    selectMode.value = !selectMode.value;
                    if (!selectMode.value) selected.value = <String>{};
                  },
                  child: DefaultTextStyle.merge(
                    // The design's `text-label-md`: 12px on a 16px line,
                    // weight 500.
                    style: TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      fontWeight: FontWeight.w500,
                    ),
                    child: Text(
                      selectMode.value
                          ? 'common.done'.i18n
                          : 'common.select'.i18n,
                    ),
                  ),
                ),
              ),
            ),
          ],
          slivers: [
            // The overnight guardrail, one screen deeper than the hub's own:
            // the user is ABOUT to commit a large batch here, so the
            // constraint this screen acts under is repeated where they act.
            // Null passthroughs (fixtures, older callers) render nothing —
            // an empty strip is noise, not information.
            if (guardrailSummary != null || freeSpaceText != null)
              SliverToBoxAdapter(
                child: Padding(
                  // The design's strip starts 16px under the header's
                  // border (the mock's `py-gutter-md` + `gap-gutter-sm`).
                  padding: const EdgeInsets.fromLTRB(
                    kDownloadPageGutter,
                    16,
                    kDownloadPageGutter,
                    0,
                  ),
                  child: _QueueGuardrailStrip(
                    summary: guardrailSummary ?? '',
                    freeSpace: freeSpaceText ?? '',
                    neededText: guardrailNeededText,
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  kDownloadPageGutter,
                  8,
                  kDownloadPageGutter,
                  0,
                ),
                // The design's SEARCH + MEDIA-TYPE row: the shared search
                // field the hub leads with, with the "Type: All" trigger
                // beside it. The trigger opens the design's media-type
                // picker sheet; hiding it when every batch is the same type
                // keeps the row from offering a filter with one choice.
                child: Row(
                  children: [
                    Expanded(
                      child: _QueueSearchField(
                        onChanged: (v) => query.value = v,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _MediaTypeTrigger(
                      label: mediaType.value.label,
                      shownTypes: shownTypes,
                      onPress: () async {
                        final picked = await _showMediaTypePickerSheet(
                          context,
                          current: mediaType.value,
                          types: shownTypes,
                          batches: batches,
                        );
                        if (picked != null) mediaType.value = picked;
                      },
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  kDownloadPageGutter,
                  8,
                  kDownloadPageGutter,
                  0,
                ),
                // The NEW design's status tabs: 28px SQUARED-ANGLE chips
                // (h-7 rounded-lg, filled primary when selected) instead of
                // the 44px stadium pills — a denser filter row. The third
                // tab is a bare "Issues". The row SCROLLS horizontally (the
                // design's own `overflow-x-auto`): three counted chips can
                // exceed a narrow card, and the row is a filter rail, not
                // wrapped content.
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final entry in [
                        (QueueTab.all, 'download.tab_all', total),
                        (QueueTab.queued, 'download.tab_queued', queued),
                        (QueueTab.attention, 'download.tab_issues', attention),
                      ]) ...[
                        FButton(
                          variant: tab.value == entry.$1
                              ? .primary
                              : .secondary,
                          size: .xs,
                          mainAxisSize: .min,
                          onPress: () => tab.value = entry.$1,
                          child: DefaultTextStyle.merge(
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: tab.value == entry.$1
                                  ? context.theme.colors.primaryForeground
                                  : entry.$1 == QueueTab.attention &&
                                        attention > 0
                                  ? context.theme.colors.download.warning
                                  : context.theme.colors.mutedForeground,
                            ),
                            child: Text(
                              entry.$2.i18n.fill({'count': _tabular(entry.$3)}),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (tab.value == QueueTab.attention && attention > 1)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    kDownloadPageGutter,
                    16,
                    kDownloadPageGutter,
                    0,
                  ),
                  child: _AttentionRetryBar(onRetryAll: onRetryAll),
                ),
              ),
            // The caption row above the list, the NEW design's shape: the
            // mock's summary row is the "Series queue" caption + the
            // expand/collapse toggle ONLY — the series/items scale lives
            // in the header (the mock's y32 line), not here.
            SliverToBoxAdapter(
              child: Padding(
                // The design's caption row sits in a 48px band (the
                // 44px control + 4px of padding under it) and the
                // first card follows 12px after the row's bottom. The
                // app's row was 44 tall with a 16px gap, so every card
                // started 4px high and the last one ended high too.
                padding: const EdgeInsets.fromLTRB(
                  kDownloadPageGutter,
                  16,
                  kDownloadPageGutter,
                  4,
                ),
                child: _QueueSummaryRow(
                  anyExpanded: expanded.value.isNotEmpty,
                  onToggleAll: () {
                    expanded.value = expanded.value.isNotEmpty
                        ? <String>{}
                        : {
                            for (final b in batches)
                              if (b.slotNumber != null) b.id,
                          };
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                // The 12 rung under the caption row: the design's card
                // list starts 12px after the caption row's bottom.
                padding: const EdgeInsets.fromLTRB(
                  kDownloadPageGutter,
                  12,
                  kDownloadPageGutter,
                  0,
                ),
                child: Column(
                  children: [
                    if (capped.isEmpty)
                      _QueueEmptyNotice()
                    // The batch list is a REORDERABLE list: the six-dot
                    // grip each card leads with drags the batch up or
                    // down, the same affordance the hub's Up Next rows
                    // use. The list owns the drag mechanics — the grab,
                    // the feedback and the space — so no card has to
                    // carry any of it.
                    // buildDefaultDragHandles is OFF: the fork's default
                    // wraps every row in a SECOND drag handle at its
                    // right edge, and the card's leading grip is the
                    // single grab zone (the same note the hub carries).
                    else
                      ReorderableListView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        buildDefaultDragHandles: false,
                        // The card paints its own surface, so the drag
                        // adds the lift and nothing else (the framework
                        // default's Material would put a second,
                        // differently-themed surface behind the card).
                        proxyDecorator: fullQueueCardDragProxy,
                        onReorderStart: onReorderStart == null
                            ? null
                            : (_) => onReorderStart!(),
                        // The freeze is released at the COMMIT, not at the
                        // end callback: the framework plays the proxy's
                        // reverse (the glide back into the slot) between
                        // the two, and releasing the freeze at the end
                        // callback let the next progress tick rebuild the
                        // list mid-animation — the dropped card SNAPPED
                        // into its slot instead of gliding back.
                        onReorderEnd: null,
                        onReorderItem: (oldIndex, newIndex) {
                          // newIndex arrives already adjusted for the
                          // removed card, so the id list takes the same
                          // remove-then-insert the backend's global order
                          // does — the host turns the ids into tasks.
                          final ids = [for (final b in capped) b.id];
                          final moved = ids.removeAt(oldIndex);
                          ids.insert(newIndex, moved);
                          onReorderBatches(ids);
                          onReorderEnd?.call();
                        },
                        children: [
                          for (var i = 0; i < capped.length; i++)
                            Padding(
                              // The 8px rung between the cards rides on
                              // the card, so the reorderable list stays a
                              // list of cards and nothing else — a
                              // SizedBox child would be draggable too.
                              padding: EdgeInsets.only(
                                bottom: i == capped.length - 1 ? 0 : 8,
                              ),
                              // The deep-link anchor: the one row the
                              // caller asked to land on gets the key the
                              // post-frame callback scrolls to.
                              key: capped[i].id == initialScrollTo
                                  ? anchorKey
                                  : ValueKey('queue-batch-${capped[i].id}'),
                              child: DownloadBatchCard(
                                batch: capped[i],
                                // The design numbers the WAITING batches
                                // `#1`, `#2`, ... in the card's leading
                                // slot. A slotted batch leads with the
                                // slot arrow instead, so it carries no
                                // number.
                                queueBadgeCount: waitingRank[capped[i].id],
                                selectMode: selectMode.value,
                                selected: selected.value.contains(capped[i].id),
                                canMoveTop:
                                    (waitingRank[capped[i].id] ?? 0) > 1,
                                // The card builds its own grab band from
                                // this index (grip + rank + cover are one
                                // drag listener). Select mode drops it for
                                // the checkbox column: a drag while
                                // picking things to delete is a gesture
                                // the user did not ask for.
                                dragIndex: selectMode.value ? null : i,
                                onToggleExpanded: () {
                                  final next = {...expanded.value};
                                  if (!next.remove(capped[i].id)) {
                                    next.add(capped[i].id);
                                  }
                                  expanded.value = next;
                                  onToggleExpanded(capped[i].id);
                                },
                                onToggleSelected: () {
                                  final next = {...selected.value};
                                  if (!next.remove(capped[i].id)) {
                                    next.add(capped[i].id);
                                  }
                                  selected.value = next;
                                },
                                onMoveTop: () {
                                  onMoveTop(capped[i].id);
                                  // A reorder IS a mutation of the
                                  // user's queue: it goes through the
                                  // same forgiving toast the removals do,
                                  // so a mis-tap costs nothing.
                                  showUndoToast(
                                    title: 'download.updated_queue'.i18n,
                                    icon: FLucideIcons.arrowUpToLine,
                                    onUndo: () {},
                                  );
                                },
                                onTogglePaused: () =>
                                    onTogglePaused(capped[i].id),
                                onStart: () => startBatches([capped[i].id]),
                                onRetryBatch: () => onRetryBatch(capped[i].id),
                                onRemoveBatch: () {
                                  final batch = capped[i];
                                  onRemoveBatches([batch.id]);
                                  showUndoToast(
                                    title: 'download.undo_removed_batches'.i18n
                                        .fill({'count': '1'}),
                                    icon: FLucideIcons.trash2,
                                    onUndo: () => onRestoreBatches([batch]),
                                  );
                                },
                                onSwitchSource: (sample) =>
                                    onSwitchSource(capped[i].id, sample),
                                onRemoveSample: (sample) {
                                  final batchId = capped[i].id;
                                  onRemoveSample(batchId, sample);
                                  showUndoToast(
                                    title: 'download.undo_removed_sample'.i18n,
                                    icon: FLucideIcons.trash2,
                                    onUndo: () => onRestoreSamples([
                                      (batchId: batchId, sample: sample),
                                    ]),
                                  );
                                },
                                onPrioritizeSample: onPrioritizeSample == null
                                    ? null
                                    : (sample) => onPrioritizeSample!(
                                        capped[i].id,
                                        sample,
                                      ),
                                onRefreshSample: onRefreshSample == null
                                    ? null
                                    : (sample) => onRefreshSample!(
                                        capped[i].id,
                                        sample,
                                      ),
                                onCancelSample: onCancelSample == null
                                    ? null
                                    : (sample) =>
                                          onCancelSample!(capped[i].id, sample),
                              ),
                            ),
                        ],
                      ),
                    // The overflow affordance: past the cap, the list
                    // offers the next window in the same shape the queue
                    // already uses for its row taps — an explicit,
                    // thumb-sized step rather than an infinite scroll
                    // the user has to babysit.
                    if (hiddenCount > 0) ...[
                      const SizedBox(height: 8),
                      _QueuePager(
                        remaining: hiddenCount,
                        total: visible.length,
                        onMore: () => visibleLimit.value += 10,
                        onAll: () => visibleLimit.value = visible.length,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 96)),
          ],
        ),
        if (selectMode.value)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _BatchActionBar(
              allSelected:
                  visible.isNotEmpty &&
                  visible.every((b) => selected.value.contains(b.id)),
              selectedCount: selected.value.length,
              startEnabled: selectedWaiting.isNotEmpty,
              onStart: () =>
                  startBatches(selectedWaiting.map((b) => b.id).toList()),
              onSelectAll: () {
                final allSelected =
                    visible.isNotEmpty &&
                    visible.every((b) => selected.value.contains(b.id));
                selected.value = allSelected
                    ? <String>{}
                    : {for (final b in visible) b.id};
              },
              onRemove: removeSelected,
            ),
          ),
      ],
    );
  }
}

/// A number in the group-separated form the queue's figures read as
/// (`1,096`, not `1096`). Counts this deep are scale statements, and the
/// separator is what makes a 4-digit count readable at a glance.
String _tabular(int value) {
  final digits = '$value'.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );
  return digits;
}

/// The overnight guardrail, one screen deeper than the hub's own strip.
///
/// The constraint readout opens the download settings — the constraint it
/// names IS a setting, so the strip is that setting's shortcut, exactly as
/// the hub's strip is. It sits BELOW the header and ABOVE the search: the
/// user reads what the queue is bound by before they narrow it.
class _QueueGuardrailStrip extends StatelessWidget {
  const _QueueGuardrailStrip({
    required this.summary,
    required this.freeSpace,
    this.neededText,
  });

  final String summary;
  final String freeSpace;

  /// The design's second strip line: `~X needed` beside the free budget,
  /// as ONE trailing figure (`~408.3 GB needed · 42.1 GB free`). Null
  /// prints the free space alone.
  final String? neededText;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    // The design's strip is TWO lines (y78/y100 in the mock): the wifi
    // summary line, then the `~X needed · Y free` budget line beneath it
    // in the WARNING amber — the budget is the figure the user checks
    // before an overnight batch, and the design marks it amber, always.
    // The i18n template already carries the "needed"/"free" words, so
    // the figures handed in must be BARE ("408.3 GB", "42.1 GB").
    // Handing it a finished phrase doubled both: "~~408.3 GB needed
    // needed \u00b7 42.1 GB free free".
    // The strip's second line joins the two halves with their own i18n
    // templates, each taking a BARE figure: the words ("needed",
    // "free") live in the template, so handing it a finished phrase
    // doubled them ("~~408.3 GB needed needed \u00b7 42.1 GB free free").
    String bareSize(String phrase) {
      final match = RegExp(r'[0-9][0-9.,]*\s*(?:[KMGT]?B)').firstMatch(phrase);
      return match?.group(0) ?? phrase;
    }

    final budget = neededText == null || neededText!.isEmpty
        ? freeSpace
        : '${'download.guardrail_needed'.i18n.fill({'size': bareSize(neededText!)})}'
              ' \u00b7 '
              '${'download.guardrail_free'.i18n.fill({'size': bareSize(freeSpace)})}';
    return MiruCard(
      child: Padding(
        // The design's guardrail strip is `p-3` (12px on every side): the
        // wifi glyph sits 13px inside the card, the summary after it, and
        // the budget line under both. The app's strip had NO horizontal
        // padding, so its glyph sat on the card's edge.
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        // (the card's own 1px border on each side completes the 58px
        // the design's strip measures)
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  FLucideIcons.wifi,
                  size: 16,
                  color: colors.mutedForeground,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // The design's strip line is 12px on an 18px line
                    // (its own `text-body-sm` scale). forui's body.sm on
                    // touch is 16px, which made the strip 68 tall where
                    // the mock's is 58.
                    style: typography.body.sm.copyWith(
                      fontSize: 12,
                      height: 18 / 12,
                      // The design's `text-body-sm` is REGULAR (400).
                      fontWeight: FontWeight.w400,
                      color: colors.mutedForeground,
                    ),
                  ),
                ),
              ],
            ),
            if (budget.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                budget,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                // The design's second strip line: 12px on an 18px line.
                style: typography.body.sm.copyWith(
                  fontSize: 12,
                  height: 18 / 12,
                  // The design's `text-body-sm` is REGULAR (400).
                  fontWeight: FontWeight.w400,
                  color: colors.download.warning,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The queue's search field: the same shared bar the hub leads with.
class _QueueSearchField extends HookWidget {
  const _QueueSearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    return searchField(
      controller: controller,
      hint: 'download.search_queue'.i18n,
      onChange: onChanged,
      onSubmit: (_) {},
    );
  }
}

class _AttentionRetryBar extends StatelessWidget {
  const _AttentionRetryBar({required this.onRetryAll});

  final VoidCallback onRetryAll;

  @override
  Widget build(BuildContext context) {
    return MiruCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'download.retry_hint'.i18n,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.theme.typography.body.xs.copyWith(
                  color: context.theme.colors.mutedForeground,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // The trailing button's own 8px inset mirrors the rail action's
            // margin, so its right edge stays a hair off the card's edge
            // while the text column keeps the page gutter.
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FButton(
                // "Retry all" is a RECOVERY action over the failures, not
                // the screen's primary goal. An outlined box said "primary";
                // the secondary variant says "this is the way to fix the
                // problem" without claiming the page.
                variant: .secondary,
                size: .sm,
                // The 40px action floor (spec): the banner's bulk recovery.
                style: downloadTextButtonStyle(context.theme.style),
                mainAxisSize: .min,
                onPress: onRetryAll,
                child: Text('download.retry_all'.i18n),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QueueEmptyNotice extends StatelessWidget {
  const _QueueEmptyNotice();

  @override
  Widget build(BuildContext context) {
    return MiruCard(
      child: Padding(
        // 16/32, not 16/32 with a horizontal: the notice is full-bleed like
        // every card here — its text centers, so only the vertical rungs
        // (32, a ladder value) matter.
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          children: [
            Text(
              'download.queue_empty_title'.i18n,
              style: context.theme.typography.body.xs,
            ),
            const SizedBox(height: 4),
            Text(
              'download.queue_empty_hint'.i18n,
              textAlign: TextAlign.center,
              style: context.theme.typography.body.xs.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BatchActionBar extends StatelessWidget {
  const _BatchActionBar({
    required this.allSelected,
    required this.selectedCount,
    required this.startEnabled,
    required this.onStart,
    required this.onSelectAll,
    required this.onRemove,
  });

  final bool allSelected;
  final int selectedCount;

  /// Start is only meaningful when at least one SELECTED batch is waiting
  /// for a slot — starting a slotted or failed batch from here would be a
  /// dead tap, so the button renders disabled instead.
  final bool startEnabled;
  final VoidCallback onStart;
  final VoidCallback onSelectAll;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 12),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            FButton(
              // A mode control like the header's "Select", so it carries
              // the same outline weight. The bar's real action is "Remove",
              // and that one is the destructive button it already is.
              variant: .outline,
              size: .sm,
              // The 40px action floor, same as the header's Select.
              // Tighter horizontal padding than the stock style so three
              // buttons plus the count fit one row at 360px.
              style: kDownloadBarButtonStyle,
              onPress: onSelectAll,
              child: Text(
                allSelected
                    ? 'common.deselect_all'.i18n
                    : 'common.select_all'.i18n,
              ),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                'download.selected_count'.i18n.fill({
                  'count': '$selectedCount',
                }),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.theme.typography.body.xs.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ),
            // The primary action of the bar: start the selected waiting
            // batches. It sits before Remove, the destructive action, per
            // the design's action order.
            FButton(
              variant: .primary,
              size: .sm,
              style: kDownloadBarButtonStyle,
              onPress: startEnabled ? onStart : null,
              prefix: const Icon(FLucideIcons.play, size: 14),
              child: Text('download.start'.i18n),
            ),
            const SizedBox(width: 4),
            FButton(
              variant: .destructive,
              size: .sm,
              // The 40px action floor: Remove is the bar's real action.
              style: kDownloadBarButtonStyle,
              onPress: selectedCount == 0 ? null : onRemove,
              prefix: const Icon(FLucideIcons.trash2, size: 14),
              child: Text('common.remove'.i18n),
            ),
          ],
        ),
      ),
    );
  }
}

/// The caption row above the batch list, the NEW design's shape: the
/// "Series queue" caption + the expand/collapse toggle. The design draws
/// the toggle as label + chevron (fs 11, muted); the scale figure lives in
/// the page header, not here.
class _QueueSummaryRow extends StatelessWidget {
  const _QueueSummaryRow({
    required this.anyExpanded,
    required this.onToggleAll,
  });

  final bool anyExpanded;
  final VoidCallback onToggleAll;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    final colors = context.theme.colors;
    return Row(
      children: [
        Text(
          'download.series_queue'.i18n,
          // The design's `text-label-sm`: 11px on a 14px line.
          style: typography.body.xs.copyWith(
            fontSize: 11,
            height: 14 / 11,
            // The design's `text-label-sm` is weight 500.
            fontWeight: FontWeight.w500,
            color: colors.mutedForeground,
          ),
        ),
        const Spacer(),
        FButton(
          variant: .ghost,
          size: .sm,
          // The design's control is a 44px-tall touch target (the
          // mock's `h-11`), and the caption row's height IS that
          // control's height — the app's xs button made the row 24
          // where the mock's is 48, and the first card started 20px
          // too high.
          //
          // Pull the toggle's box left by its own trailing inset so the
          // LABEL lines up with the column's right edge — a ghost
          // button's padding would otherwise hang the text inside the
          // gutter.
          style: kDownloadBarTrailingStyle,
          mainAxisSize: MainAxisSize.min,
          onPress: onToggleAll,
          // The design's control is the LABEL ALONE ("Collapse all") —
          // no chevron beside it. The glyph was app decoration, and it
          // put a second affordance on a row whose only action is the
          // label.
          child: DefaultTextStyle.merge(
            style: TextStyle(fontSize: 11, color: colors.mutedForeground),
            child: Text(
              (anyExpanded ? 'download.collapse_all' : 'download.expand_active')
                  .i18n,
            ),
          ),
        ),
      ],
    );
  }
}

/// Whether a batch belongs to a facet value: the batch model's own
/// [DownloadQueueBatch.category] field, already stamped by the adapters
/// from the task's category, decides — the facet never re-derives it.
bool _batchHasType(DownloadQueueBatch batch, DownloadMediaFilter type) =>
    switch (type) {
      DownloadMediaFilter.all => true,
      DownloadMediaFilter.video => batch.category.name == 'video',
      DownloadMediaFilter.manga => batch.category.name == 'manga',
      DownloadMediaFilter.novel => batch.category.name == 'novel',
    };

/// The design's media-type facet over the queue: All, then the media
/// types the batches carry. It IS the downloads area's shared
/// [DownloadMediaFilter] facet (the hub chips and the offline library
/// already filter on it) — one facet type, not a queue-local clone; the
/// batch model's own [DownloadQueueBatch.category] is its source of truth.
typedef _QueueMediaType = DownloadMediaFilter;

extension on _QueueMediaType {
  /// The trigger's label: `Type: All` in the design's wording.
  String get label => switch (this) {
    DownloadMediaFilter.all => 'download.media_all_types'.i18n,
    DownloadMediaFilter.video => 'search.tab_anime'.i18n,
    DownloadMediaFilter.manga => 'search.tab_manga'.i18n,
    DownloadMediaFilter.novel => 'download.media_novels'.i18n,
  };
}

/// The design's "Type: All" trigger: an 44px bordered box with the label
/// and a chevron-down, docked right of the search field.
class _MediaTypeTrigger extends StatelessWidget {
  const _MediaTypeTrigger({
    required this.label,
    required this.shownTypes,
    required this.onPress,
  });

  final String label;
  final List<_QueueMediaType> shownTypes;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    // One type present (only `All`): the trigger would open a sheet with
    // a single row — a control that cannot change anything.
    if (shownTypes.length <= 1) return const SizedBox.shrink();
    return FButton(
      variant: .outline,
      size: .sm,
      style: downloadTextButtonStyle(
        context.theme.style,
        minHeight: 44,
        horizontalPadding: 12,
      ),
      mainAxisSize: .min,
      onPress: onPress,
      suffix: Icon(
        FLucideIcons.chevronDown,
        size: 14,
        color: context.theme.colors.mutedForeground,
      ),
      child: DefaultTextStyle.merge(
        // The design's `text-label-sm`: 11px on a 14px line, weight 500.
        style: TextStyle(
          fontSize: 11,
          height: 14 / 11,
          fontWeight: FontWeight.w500,
        ),
        child: Text(
          'download.filter_media_type'.i18n.fill({'type': label}),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

/// The design's media-type picker bottom sheet: grab handle, title, X
/// close, and a bordered options list — a check on the active row, the
/// type's count on the right. Built on the same showFSheet + SafeArea +
/// MiruCard skeleton the prefs sheet uses (forui's FSheet lays its body
/// out at its own height and overflowed the rows).
Future<_QueueMediaType?> _showMediaTypePickerSheet(
  BuildContext context, {
  required _QueueMediaType current,
  required List<_QueueMediaType> types,
  required List<DownloadQueueBatch> batches,
}) {
  return showFSheet<_QueueMediaType>(
    context: context,
    side: .btt,
    // A BOTTOM sheet's ratio must cap the HEIGHT only, but forui applies
    // it to the width too — the prefs sheet's note. Unconstraining the
    // width keeps the full-bleed sheet.
    constraints: const BoxConstraints(maxWidth: double.infinity),
    builder: (context) =>
        _MediaTypePickerSheet(current: current, types: types, batches: batches),
  );
}

class _MediaTypePickerSheet extends StatelessWidget {
  const _MediaTypePickerSheet({
    required this.current,
    required this.types,
    required this.batches,
  });

  final _QueueMediaType current;
  final List<_QueueMediaType> types;
  final List<DownloadQueueBatch> batches;

  int _countFor(_QueueMediaType type) => type == _QueueMediaType.all
      ? batches.length
      : batches.where((b) => _batchHasType(b, type)).length;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The design's handle: a 36×4 rounded bar centred above the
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
                    'download.filter_media_sheet'.i18n,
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
            MiruCard(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < types.length; i++) ...[
                    if (i > 0) const FDivider(),
                    _MediaTypeRow(
                      type: types[i],
                      active: current == types[i],
                      count: _countFor(types[i]),
                      onTap: () => Navigator.of(context).pop(types[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One options row: the check box column (16px glyph cell), the label, and
/// the type's count right — the design's h-11 row exactly.
class _MediaTypeRow extends StatelessWidget {
  const _MediaTypeRow({
    required this.type,
    required this.active,
    required this.count,
    required this.onTap,
  });

  final _QueueMediaType type;
  final bool active;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return FTappable(
      onPress: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: active
                  ? Icon(FLucideIcons.check, size: 16, color: colors.primary)
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                type.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.sm.copyWith(
                  fontWeight: active ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '$count',
              style: typography.body.xs.copyWith(color: colors.mutedForeground),
            ),
          ],
        ),
      ),
    );
  }
}

/// The list's overflow affordance: past the render cap, one tap reveals
/// the next window of batches (or all of them) instead of forcing a
/// silent 100-row scroll.
class _QueuePager extends StatelessWidget {
  const _QueuePager({
    required this.remaining,
    required this.total,
    required this.onMore,
    required this.onAll,
  });

  final int remaining;
  final int total;
  final VoidCallback onMore;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FButton(
            variant: .outline,
            size: .sm,
            style: downloadTextButtonStyle(context.theme.style),
            mainAxisSize: MainAxisSize.max,
            onPress: onMore,
            // The label ellipsises inside the button's box: 'Show 10 more
            // (20 left)' overflowed the Expanded button's fixed content
            // row by 146px and painted the stripes across the list.
            builder: downloadButtonLabel(
              'download.show_more_batches'.i18n.fill({
                'count': '${remaining < 10 ? remaining : 10}',
                'left': '$remaining',
              }),
            ),
          ),
        ),
        const SizedBox(width: 8),
        FButton(
          variant: .outline,
          size: .sm,
          style: downloadTextButtonStyle(context.theme.style),
          mainAxisSize: MainAxisSize.min,
          onPress: onAll,
          builder: downloadButtonLabel(
            'download.show_all_batches'.i18n.fill({'count': '$total'}),
          ),
        ),
      ],
    );
  }
}
