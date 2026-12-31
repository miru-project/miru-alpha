import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/downloads_spacing.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/ui/features/download/widget/download_media_chips.dart';
import 'package:miru_alpha/ui/features/download/widget/start_slot_sheet.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_empty_state.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// The downloads landing screen: what is running now, what is up next, what
/// is already saved — and the guardrails (Wi-Fi only, free space, items that
/// need attention) above them.
///
/// Pure presentation: every mutation leaves through a callback, so the same
/// view serves the live provider-backed screen and the catalog fixtures.
class DownloadsHubView extends HookConsumerWidget {
  const DownloadsHubView({
    super.key,
    required this.model,
    required this.onFilterChanged,
    required this.onOpenQueue,
    required this.onOpenAttention,
    required this.onOpenLibrary,
    required this.onOpenEntry,
    required this.onRetryAll,
    required this.onPauseAll,
    required this.onToggleSlot,
    required this.onToggleBatch,
    required this.onStartBatch,
    required this.onQueueBatch,
    required this.onCancelSlot,
    required this.onRestoreSlot,
    required this.onReorderQueue,
    this.onReorderStart,
    this.onReorderEnd,
    required this.onRemoveBatch,
    required this.onRestoreBatch,
    this.onOpenPreferences,
    this.onBrowseExtensions,
    this.initialFilter = DownloadMediaFilter.all,
    this.initialExpandedSlotIds = const {},
    this.initialExpandedRowIds = const {},
  });

  final DownloadsHubModel model;
  final DownloadMediaFilter initialFilter;

  /// Navigates to the full queue. When [batchId] is non-null the queue
  /// screen opens positioned at that batch (the slot card's backlog figure
  /// deep-links to it).
  final void Function([String? batchId]) onOpenQueue;

  /// The slots that start expanded — the catalog's mockup story seeds them
  /// so the design reference's card states are reviewable on their own; the
  /// live screen starts with everything collapsed, like the app does.
  final Set<String> initialExpandedSlotIds;

  /// The queue rows that start with their drawers open — the mirror of
  /// [initialExpandedSlotIds] for the batch rows, seeded by the catalog's
  /// mockup story and the render harness so every drawer state is
  /// reviewable on its own.
  final Set<String> initialExpandedRowIds;
  final ValueChanged<DownloadMediaFilter> onFilterChanged;

  /// Opens the queue's "Needs attention" tab — the banner's way to take
  /// the user to the failures it just named.
  final VoidCallback onOpenAttention;
  final VoidCallback onOpenLibrary;
  final ValueChanged<DownloadLibraryEntry> onOpenEntry;
  final VoidCallback onRetryAll;
  final VoidCallback onPauseAll;
  final ValueChanged<DownloadSlotItem> onToggleSlot;
  final ValueChanged<DownloadSlotItem> onCancelSlot;

  /// Pauses or resumes every task of an Up Next batch — the row's
  /// play/pause button. Null (read-only slices) hides the button.
  final ValueChanged<DownloadQueueBatch>? onToggleBatch;

  /// Starts a waiting batch in a slot; [displaceBatchId] names the slot's
  /// occupant the user chose to replace in the choose-slot sheet.
  final void Function(DownloadQueueBatch, {String? displaceBatchId})
  onStartBatch;

  /// Moves a waiting batch to the FRONT of the order without starting it:
  /// it starts when a slot frees up on its own.
  final void Function(DownloadQueueBatch) onQueueBatch;

  /// Puts a cancelled active slot back (the undo path). Cancelling a running
  /// download throws away the bytes already fetched, so it goes through the
  /// same forgiving toast the queue rows use.
  final ValueChanged<DownloadSlotItem> onRestoreSlot;
  final void Function(int oldIndex, int newIndex) onReorderQueue;

  /// Drag lifecycle: the host freezes stream updates while a drag runs, so
  /// a progress tick cannot rebuild the list out from under the gesture.
  final VoidCallback? onReorderStart;
  final VoidCallback? onReorderEnd;
  final ValueChanged<DownloadQueueBatch> onRemoveBatch;

  /// Puts a removed batch back where it was (the undo path).
  final ValueChanged<DownloadQueueBatch> onRestoreBatch;

  /// Download preferences; null hides the header action until wired.
  final VoidCallback? onOpenPreferences;

  /// Opens the extensions tab.
  ///
  /// It is the empty state's one action: the downloads area cannot start a
  /// download by itself, so the only way forward from an empty one is back
  /// to where downloads are started.
  final VoidCallback? onBrowseExtensions;

  bool _matches(proto.DownloadCategory category, DownloadMediaFilter filter) =>
      filter == DownloadMediaFilter.all ||
      DownloadMediaFilter.fromCategory(category) == filter;

  /// Cancelling a running download throws away the bytes already fetched, so
  /// it goes through the same forgiving toast the queue rows use.
  void _cancelSlot(DownloadSlotItem slot) {
    onCancelSlot(slot);
    showUndoToast(
      title: 'download.undo_cancelled_slot'.i18n.fill({'title': slot.title}),
      icon: FLucideIcons.x,
      onUndo: () => onRestoreSlot(slot),
    );
  }

  /// Per-facet row counts for the chip labels (`Video · 2`).
  ///
  /// The count is SERIES (one row per series across the three sections) and
  /// it covers what the chips actually filter — the hub's three sections —
  /// so a chip can never advertise a number the screen does not show.
  Map<DownloadMediaFilter, int> _facetCounts() {
    final counts = <DownloadMediaFilter, int>{};
    for (final facet in DownloadMediaFilter.values) {
      counts[facet] = 0;
    }
    // The All chip's count is the SERIES it filters (one row per series
    // across the three sections) — the same unit the per-facet chips use,
    // so the row stays self-consistent: `All · 9` beside `Video · 4`
    // means "of the 9 rows on this screen, 4 are video", exactly what the
    // reference's row reads like.
    counts[DownloadMediaFilter.all] =
        model.slots.length + model.queue.length + model.recentOffline.length;
    void count(proto.DownloadCategory category) {
      counts[DownloadMediaFilter.fromCategory(category)] =
          (counts[DownloadMediaFilter.fromCategory(category)] ?? 0) + 1;
    }

    for (final slot in model.slots) {
      count(slot.category);
    }
    for (final batch in model.queue) {
      count(batch.category);
    }
    for (final entry in model.recentOffline) {
      count(entry.category);
    }
    return counts;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = useState(initialFilter);
    // The expanded slots are the VIEW's state: the provider rebuilds the
    // slot list on every tick, so an `expanded` flag on the model would be
    // wiped between frames. A SET — several cards can be open at once, the
    // user is comparing transfer panels, not paging through them (the
    // single-id constraint made every expand close the previous card).
    final expandedSlotIds = useState<Set<String>>(initialExpandedSlotIds);

    // The switch-source sheet's choice: the slot's displayed extension is
    // the VIEW's state (the provider rebuilds the slot list every tick, so
    // a flag on the model would be wiped), the same shape the expanded
    // flag uses. The undo toast restores it.
    final sourceOverrides = useState<Map<String, String>>({});
    // The Up Next rows' drawers: a SET (several batches can be open at once —
    // they are lists of what is queued, not detail panels fighting for
    // space), keyed by batch id and rebuilt-safely like expandedSlotId.
    final expandedRowIds = useState<Set<String>>(initialExpandedRowIds);

    void removeBatch(DownloadQueueBatch batch) {
      onRemoveBatch(batch);
      showUndoToast(
        title: 'download.undo_removed_batch'.i18n.fill({'title': batch.title}),
        icon: FLucideIcons.trash2,
        onUndo: () => onRestoreBatch(batch),
      );
    }

    final slots = model.slots
        .where((s) => _matches(s.category, filter.value))
        .toList();

    // The slots as displayed: a switched source rides the card's extension
    // line until the task itself is re-linked (the core carries no switch
    // RPC yet — the sheet says so honestly).
    final shownSlots = [
      for (final slot in slots)
        if (sourceOverrides.value.containsKey(slot.id))
          slot.copyWith(extLabel: sourceOverrides.value[slot.id]!)
        else
          slot,
    ];
    final queue = model.queue
        .where((b) => _matches(b.category, filter.value))
        .toList();
    final queuedUnits = queue.fold<int>(0, (sum, b) => sum + b.count);
    final library = model.recentOffline
        .where((e) => _matches(e.category, filter.value))
        .toList();

    // Is the downloads area GLOBALLY empty — nothing running, nothing
    // queued, nothing saved — or merely empty under the current filter or
    // search term?
    //
    // The two cases need different screens. A globally empty area has
    // nothing to filter, so the search field, the chip rail, the status
    // strip and the three section headers are all dead weight: they spend
    // the whole viewport saying there is no content while offering buttons
    // that have nothing to act on. A filtered-empty area, by contrast,
    // still HAS content on the screen — the user just narrowed it — so it
    // keeps its chrome and says why the section is empty.
    final globallyEmpty =
        model.slots.isEmpty &&
        model.queue.isEmpty &&
        model.recentOffline.isEmpty &&
        model.attentionCount == 0;

    return MiruScaffold.mobile(
      contentWidth: kDownloadPageWidth,
      childPad: false,
      sliverHeaders: [
        // The hub is a BOTTOM-NAV TAB, so its title bar is the Favorite
        // tab's: the shared header with the big bold title, no back chevron
        // (a tab has nowhere to go back to), and the bar collapsing away on
        // scroll like its sibling tab does.
        FlexibleHeaderDelegate(
          maxExtent: 56,
          minExtent: 0,
          scrollPosition: useValueNotifier(0.0),
          builder: (context, shrinkOffset, shrinkProgress) {
            return DownloadsScreenHeader(
              title: 'download.page_title'.i18n,
              trailing: FButton.icon(
                variant: .ghost,
                size: .sm,
                // The design's app-bar door: a 44px STADIUM hit box with
                // a 20px glyph — the app-bar shape, not the in-card r8
                // square the body controls use.
                style: downloadHeaderIconButtonStyle(context.theme.style),
                onPress: onOpenPreferences,
                // The glyph alone says nothing to a screen reader.
                semanticsLabel: 'download.open_preferences'.i18n,
                child: const Icon(FLucideIcons.slidersHorizontal, size: 20),
              ),
            );
          },
        ),
      ],
      slivers: [
        // A GLOBALLY EMPTY downloads area owns the whole screen below the
        // title bar. The chip rail, the guardrail strip and the three
        // section headers all go away, because with nothing downloaded
        // there is nothing to filter and nothing for their buttons to act on.
        //
        // A FILTERED-empty area is a different case: the screen still has
        // content behind the filter, so it keeps its chrome and says why
        // the visible slice is empty. (The filter chips are the only chrome
        // here — the reference layout carries no search field on this tab.)
        if (globallyEmpty)
          DownloadsEmptyState(
            onBrowseExtensions:
                onBrowseExtensions ??
                () => showSimpleToast('download.empty_browse_extensions'.i18n),
          )
        else ...[
          // The reference layout opens straight on the media-type chips —
          // no search field on this tab (the queue carries its own).
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                kDownloadPageGutter,
                16,
                kDownloadPageGutter,
                0,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                clipBehavior: Clip.none,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: [
                    for (final facet in DownloadMediaFilter.values)
                      AppFilterPill(
                        key: ValueKey('hub-chip-${facet.name}'),
                        label: _chipLabel(facet),
                        selected: filter.value == facet,
                        onTap: () {
                          filter.value = facet;
                          onFilterChanged(facet);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                kDownloadPageGutter,
                16,
                kDownloadPageGutter,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HubGuardrailStrip(
                    summary: model.guardrailSummary,
                    freeSpace: model.freeSpaceText,
                    waitingForNetwork: model.waitingForNetwork,
                    onOpenPreferences: onOpenPreferences ?? () {},
                    neededText: model.guardrailNeededText,
                    tight: model.guardrailTight,
                  ),
                  // The reference keeps the banner in every chip slice: the
                  // failures are global counts, not a per-facet facet.
                  if (model.attentionCount > 0) ...[
                    const SizedBox(height: 8),
                    HubAttentionBanner(
                      count: model.attentionCount,
                      title: 'download.attention_title'.i18n.fill({
                        'count': '${model.attentionCount}',
                      }),
                      subtitle: _attentionSubtitle(
                        model,
                        causes: model.attentionCauses,
                      ),
                      onRetryAll: onRetryAll,
                      onOpen: onOpenAttention,
                    ),
                  ],
                ],
              ),
            ),
          ),
          _sectionGap(),
          _downloadingSection(
            context,
            shownSlots,
            filter.value,
            expandedSlotIds,
            onSwitchSource: (slot, source) {
              final previous = slot.extLabel;
              sourceOverrides.value = {
                ...sourceOverrides.value,
                slot.id: source,
              };
              // The design's switch answers with the same undo toast the
              // removal path uses.
              showUndoToast(
                title: 'download.switched_to'.i18n.fill({
                  'title': slot.title,
                  'source': source,
                }),
                icon: FLucideIcons.refreshCw,
                onUndo: () {
                  sourceOverrides.value = {
                    ...sourceOverrides.value,
                    slot.id: previous,
                  };
                },
              );
            },
          ),
          _sectionGap(),
          _upNextSection(
            context,
            queue,
            queuedUnits,
            expandedRowIds: expandedRowIds,
            onOpenQueue: onOpenQueue,
            onReorder: onReorderQueue,
            onReorderStart: onReorderStart,
            onReorderEnd: onReorderEnd,
            onRemove: removeBatch,
            onToggleBatch: onToggleBatch,
            onStartBatch: onStartBatch,
            onQueueBatch: onQueueBatch,
          ),
          _sectionGap(),
          _recentOfflineSection(
            context,
            library,
            onOpenLibrary: onOpenLibrary,
            onOpenEntry: onOpenEntry,
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }

  /// The attention banner's one-line cause: what failed, then how many of
  /// the batch's units are still queued behind them. The causes REPLACE the
  /// generic "N failed links" when the backend named them — printing both
  /// read as a stutter ("1 expired HLS link · 1 rate-limited · Link expired
  /// · Rate-limited").
  String _attentionSubtitle(DownloadsHubModel model, {List<String>? causes}) {
    final base = causes != null && causes.isNotEmpty
        ? causes.join(' · ')
        : model.attentionSubtitle;
    if (model.attentionQueuedCount > 0) {
      return '$base · '
              'download.attention_still_queued'
          .i18n
          .fill({'count': '${model.attentionQueuedCount}'});
    }
    return base;
  }

  /// The running unit's byte line WITHOUT the ETA tail — the detail
  /// panel's own `248 / 384 MB` figure. The model carries only the combined
  /// meta line (`248 / 384 MB · 44s left`), so the head before the last
  /// separator is the size pair.
  String _sizeDetailOf(DownloadSlotItem slot) {
    final meta = slot.metaText.trim();
    if (meta.isEmpty) return '—';
    final idx = meta.lastIndexOf(' · ');
    return idx == -1 ? meta : meta.substring(0, idx);
  }

  /// The design's `gap-gutter-lg` between the page's stacked blocks.
  Widget _sectionGap() => const SliverToBoxAdapter(child: SizedBox(height: 24));

  /// The chip label: the facet's own name with its `· N` series count —
  /// every facet INCLUDING All, matching the reference's rendered row
  /// (`All · 28`, `Video · 4`). A count of zero drops the suffix.
  String _chipLabel(DownloadMediaFilter facet) {
    final base = DownloadMediaChips.labelFor(facet);
    final count = _facetCounts()[facet] ?? 0;
    return count == 0 ? base : '$base · $count';
  }

  Widget _downloadingSection(
    BuildContext context,
    List<DownloadSlotItem> slots,
    DownloadMediaFilter filter,
    ValueNotifier<Set<String>> expandedSlotIds, {
    void Function(DownloadSlotItem slot, String source)? onSwitchSource,
  }) {
    /// Toggles one slot's detail panel; the others keep their state.
    void toggleExpandedSlot(String id) {
      final next = {...expandedSlotIds.value};
      next.contains(id) ? next.remove(id) : next.add(id);
      expandedSlotIds.value = next;
    }

    final running = slots.where((s) => !s.paused).length;
    // The section header only shows when the section has something in it.
    //
    // A header with a "Pause all" button over an empty section is a
    // control that cannot do anything: the user taps it and nothing
    // happens. So an empty section contributes no header and no button —
    // only the reason it is empty, if the reason is the filter (the user
    // narrowed the screen and needs to be told why it looks empty).
    //
    // The exception is the globally-empty case, which never reaches here:
    // it renders the consolidated empty state instead.
    if (slots.isEmpty) {
      // Under a filter, say so: the content is still there, just not in
      // this slice. With no filter, there is genuinely nothing, and the
      // consolidated empty state owns the screen.
      if (filter != DownloadMediaFilter.all) {
        return SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              kDownloadPageGutter,
              0,
              kDownloadPageGutter,
              0,
            ),
            child: _helperLine(context, 'download.no_active_in_filter'.i18n),
          ),
        );
      }
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final queuedUnits = slots.fold<int>(
      0,
      (sum, s) => sum + (s.batchTotal - s.batchDone).clamp(0, 1 << 31),
    );
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          kDownloadPageGutter,
          0,
          kDownloadPageGutter,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HubSectionHeader(
              title: 'download.downloading'.i18n,
              // The design's meta is the WORK figure ('2 active · 1,008
              // left'), not the slot occupancy — slots/2 is app chrome.
              meta: 'download.slots_active_left'.i18n.fill({
                'active': '$running',
                'left': hubThousands(queuedUnits),
              }),
              actionLabel: slots.any((s) => !s.paused)
                  ? 'download.pause_all'.i18n
                  : 'download.resume_all'.i18n,
              onAction: onPauseAll,
            ),
            const SizedBox(height: 8),
            Column(
              children: [
                for (final slot in slots) ...[
                  HubSlotCard(
                    title: slot.title,
                    coverUrl: slot.coverUrl,
                    batchDone: slot.batchDone,
                    batchTotal: slot.batchTotal,
                    unitLabel: slot.unitLabel,
                    unitTitle: slot.unitTitle,
                    extLabel: slot.extLabel,
                    formatLabel: slot.formatLabel,
                    progress: slot.progress,
                    metaText: slot.metaText,
                    rateText: slot.rateText,
                    transferLabel: slot.transferLabel,
                    nextUnitLabel: slot.nextUnitLabel,
                    sizeDetail: _sizeDetailOf(slot),
                    backlogText: slot.batchRemainingText.isNotEmpty
                        ? slot.batchRemainingText
                        : 'download.queued_count'.i18n.fill({
                            'count': hubThousands(
                              (slot.batchTotal - slot.batchDone).clamp(
                                0,
                                1 << 31,
                              ),
                            ),
                          }),
                    paused: slot.paused,
                    canceling: false,
                    expanded: expandedSlotIds.value.contains(slot.id),
                    onToggleExpanded: () => toggleExpandedSlot(slot.id),
                    onTogglePause: () => onToggleSlot(slot),
                    onCancel: () => _cancelSlot(slot),
                    onSwitchSource: () =>
                        onSwitchSource?.call(slot, slot.extLabel),
                    onOpenDetail: () => toggleExpandedSlot(slot.id),
                    onOpenBacklog: slot.batchId.isEmpty
                        ? null
                        : () => onOpenQueue(slot.batchId),
                  ),
                  if (slot != slots.last) const SizedBox(height: 8),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _upNextSection(
    BuildContext context,
    List<DownloadQueueBatch> queue,
    int queuedUnits, {

    required ValueNotifier<Set<String>> expandedRowIds,
    required void Function([String? batchId]) onOpenQueue,
    required void Function(int oldIndex, int newIndex) onReorder,
    VoidCallback? onReorderStart,
    VoidCallback? onReorderEnd,
    required ValueChanged<DownloadQueueBatch> onRemove,
    required ValueChanged<DownloadQueueBatch>? onToggleBatch,
    required void Function(DownloadQueueBatch, {String? displaceBatchId})
    onStartBatch,
    required void Function(DownloadQueueBatch) onQueueBatch,
  }) {
    // The header only shows when there is something queued. A "View all"
    // door over an empty queue is a control that cannot do anything.
    if (queue.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          kDownloadPageGutter,
          0,
          kDownloadPageGutter,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HubSectionHeader(
              title: 'download.up_next'.i18n,
              // The design's meta counts SERIES (`26 series`), not the
              // episodes those series carry: an episode total here would
              // read as nine hundred-plus against four rows on screen.
              // ONE count with its unit; the door is plain "View all" (a
              // second bare number beside "4 series" read as a mismatch).
              meta: 'download.series_count'.i18n.fill({
                'count': hubThousands(model.queueTotalCount),
              }),
              onOpen: () => onOpenQueue(),
              doorLabel: 'common.view_all_plain'.i18n,
            ),
            const SizedBox(height: 8),
            HubListCard(
              children: [
                ReorderableListView(
                  // The list's identity is STABLE — it does not follow the
                  // row order.
                  //
                  // An order-following key rebuilt the WHOLE list the
                  // moment the order landed, and a rebuilt list has no
                  // animation: the row that was dragged SNAPPED into its
                  // new slot while the rest of the list re-laid out around
                  // it (the user saw the rows swap back and then the text
                  // change again, without animation).
                  //
                  // The order-following key was a workaround for a drag
                  // that "reported no index change" — the real cause was
                  // the missing item extent (the dragged row's proxy was a
                  // 1px box, so the drop never landed). With the fixed
                  // extent the rows carry stable keys (the batch id) and
                  // the framework's own keyed matching keeps the list's
                  // state — and its animation — across the reorder.
                  key: const ValueKey('up-next-queue'),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  // The framework's DEFAULT trailing drag handles are OFF:
                  // material_ui's list defaults buildDefaultDragHandles to
                  // true, which wrapped every row in a SECOND drag handle at
                  // its right edge — the "=" glyph six rating rounds kept
                  // finding beside the X. Each row's front thumb (the grip
                  // + rank chip inside one ReorderableDragStartListener) is
                  // the single grab zone.
                  buildDefaultDragHandles: false,
                  // The lifted row keeps the list card's surface — the
                  // framework default would wrap it in a bare Material
                  // (a second surface in the Material default colour).
                  proxyDecorator: hubQueueDragProxy,
                  // The COMMIT fires at the END of the recovery: the
                  // framework plays the proxy's reverse (the glide back
                  // into the slot) and only then hands over the new order.
                  //
                  // The stream freeze is released HERE rather than at
                  // `onReorderEnd`: the end callback fires at the START of
                  // the recovery, so releasing the freeze there let the
                  // next progress tick rebuild the list mid-animation and
                  // the dropped row SNAPPED into its slot instead of
                  // gliding back (the reported "the tile does not
                  // recover").
                  onReorderItem: (oldIndex, newIndex) {
                    onReorder(oldIndex, newIndex);
                    onReorderEnd?.call();
                  },
                  // Freeze stream updates for the duration of the drag: a
                  // progress tick rebuilding the list mid-gesture cancels
                  // it outright — the drop vanished, which reads as "the
                  // drag doesn't work".
                  onReorderStart: onReorderStart == null
                      ? null
                      : (index) => onReorderStart(),
                  onReorderEnd: null,
                  children: [
                    for (var i = 0; i < queue.length; i++) ...[
                      HubQueueRow(
                        key: ValueKey(queue[i].id),
                        // The row builds its grab band from this index
                        // (grip + rank are one drag listener), so the drag
                        // starts on the tile's FRONT THUMB.
                        dragIndex: i,
                        title: queue[i].title,
                        meta: queue[i].paused
                            // "Next · Paused": with the `#n` rank chip gone,
                            // the paused state needs the section's meaning
                            // spelled out — a bare "Paused" read as a dead
                            // row rather than held work.
                            ? '${'download.next_paused'.i18n} · ${queueMeta(queue[i])}'
                            : queueMeta(queue[i]),
                        paused: queue[i].paused,
                        onOpen: () => onOpenQueue(queue[i].id),
                        // NO move-to-top button: the drag handle is the
                        // reorder affordance and a second one beside it
                        // (the double-chevron) reads as clutter. Dragging a
                        // row to the top does the same job.
                        onToggleStart: onToggleBatch == null
                            ? () {}
                            : () {
                                // The sheet ALWAYS opens — there is no
                                // "a slot is free, so just start it"
                                // shortcut, and no start-now option inside
                                // it either. A shortcut replaced one of the
                                // running downloads without asking (the
                                // user pressed play on a waiting row and
                                // a slot's occupant was displaced
                                // silently), and the choice is the user's:
                                // which slot, if any, the started batch
                                // takes.
                                showStartSlotSheet(
                                  context,
                                  // Only the RUNNING cards are swappable
                                  // occupants: a paused card holds no slot,
                                  // so listing it offered a "swap" that
                                  // displaced nothing and numbered the
                                  // options past the cap (3 options for a
                                  // cap of 2).
                                  // EVERY card is a swappable occupant —
                                  // the paused ones too. A held card still
                                  // holds its slot's identity (it is the
                                  // work that slot would run), so the user
                                  // must be able to say WHICH one the
                                  // started batch replaces. Listing only
                                  // the running ones hid the held entries
                                  // from the choice entirely.
                                  occupants: [
                                    for (
                                      var s = 0, slot = 0;
                                      s < model.slots.length;
                                      s++
                                    )
                                      DownloadQueueBatch(
                                        // The BATCH id — the detail
                                        // entry key the host's displace
                                        // fan-out resolves tasks through.
                                        // The task id never matches it.
                                        id: model.slots[s].batchId,
                                        title: model.slots[s].title,
                                        count: model.slots[s].batchTotal,
                                        sizeBytes: 0,
                                        extLabel: model.slots[s].extLabel,
                                        formatLabel: model.slots[s].formatLabel,
                                        paused: model.slots[s].paused,
                                        expanded: false,
                                        issues: 0,
                                        samples: const [],
                                        // Numbered over EVERY card, so the
                                        // number matches the card's
                                        // position in the Downloading
                                        // section (running first, then the
                                        // held ones).
                                        slotNumber: ++slot,
                                      ),
                                  ],
                                  targetTitle: queue[i].title,
                                  slotCapacity: model.maxSlots,
                                  onSwapSlot: (displaceBatchId) => onStartBatch(
                                    queue[i],
                                    displaceBatchId: displaceBatchId,
                                  ),
                                  // "Queue as #1 Next" does NOT start the
                                  // batch: it only moves it to the front of
                                  // the order, and it starts when a slot
                                  // frees up on its own. A separate callback
                                  // from the swap, which DOES start it.
                                  onQueueNext: () => onQueueBatch(queue[i]),
                                );
                              },
                        onRemove: () => onRemove(queue[i]),
                        // The hairline is the ROW's own footer, not a list
                        // child: the reorderable list gives every child the
                        // same extent, so a 1px rule as a list child is
                        // stretched into a full empty band between the
                        // rows.
                        showDivider: i != queue.length - 1,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The Up Next row's meta line: `18 episodes · 6.4 GB · 2 sources · MP4 · 1080p`.
  /// [downloadUnitLabel] already carries the count (`18 episodes`), so the
  /// raw count is NOT prefixed again — a second `18 ` before it read as a
  /// stutter ("18 18 episodes").
  String queueMeta(DownloadQueueBatch batch) {
    final parts = <String>[
      downloadUnitLabel(batch.category, batch.count),
      // The label knows its unit (MB / pages); an HLS stream's figure is
      // a segment count -- transport detail, not size -- so it is dropped.
      if (!batch.formatLabel.contains('HLS'))
        batch.sizeLabel.isNotEmpty
            ? batch.sizeLabel
            : formatBytes(batch.sizeBytes),
      batch.formatLabel,
    ];
    return parts.where((p) => p.isNotEmpty).join(' · ');
  }

  Widget _recentOfflineSection(
    BuildContext context,
    List<DownloadLibraryEntry> library, {
    required VoidCallback onOpenLibrary,
    required ValueChanged<DownloadLibraryEntry> onOpenEntry,
  }) {
    // The header only shows when there is something saved. An "Offline
    // Library" door over an empty library cannot do anything.
    if (library.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final storedBytes = model.libraryTotalBytes > 0
        ? model.libraryTotalBytes
        : library.fold<int>(0, (sum, e) => sum + e.sizeBytes);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          kDownloadPageGutter,
          0,
          kDownloadPageGutter,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HubSectionHeader(
              title: 'download.recent_offline'.i18n,
              meta: formatBytes(storedBytes),
              onOpen: onOpenLibrary,
              doorLabel: 'common.view_all'.i18n.fill({
                'count': '${model.libraryTotalCount}',
              }),
            ),
            const SizedBox(height: 8),
            HubListCard(
              children: [
                for (var i = 0; i < library.length; i++)
                  HubLibraryRow(
                    coverUrl: library[i].coverUrl,
                    title: library[i].title,
                    extLabel: library[i].extDisplay,
                    formatLabel: library[i].formatLabel,
                    summary: _librarySummary(library[i]),
                    openLabel: 'download.open_offline'.i18n.fill({
                      'title': library[i].title,
                    }),
                    onOpen: () => onOpenEntry(library[i]),
                    onTap: () => onOpenEntry(library[i]),
                    isVideo:
                        library[i].category == proto.DownloadCategory.video,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// `12 episodes · 4.2 GB` — the design's library meta line.
  String _librarySummary(DownloadLibraryEntry entry) {
    final count = entry.countLabel;
    final size = formatBytes(entry.sizeBytes);
    return count.isEmpty ? size : '$count · $size';
  }

  /// A line of muted helper text, with no card around it.
  ///
  /// It replaces the old empty-panel cards: a bordered box around the words
  /// "nothing here" is visual noise for a section that has no content, and
  /// the border is what made the empty hub read as three broken boxes.
  Widget _helperLine(BuildContext context, String message) {
    return Padding(
      // The page's own gutter + an 8px rung: the notice aligns its text to
      // the column every section header uses.
      padding: const EdgeInsets.symmetric(
        horizontal: kDownloadPageGutter,
        vertical: 8,
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: context.theme.typography.body.sm.copyWith(
          color: context.theme.colors.mutedForeground,
        ),
      ),
    );
  }
}
