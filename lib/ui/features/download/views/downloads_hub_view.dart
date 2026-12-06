import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:miru_alpha/ui/features/download/widget/download_media_chips.dart';
import 'package:miru_alpha/ui/features/download/widget/download_slot_card.dart';
import 'package:miru_alpha/ui/features/download/widget/download_queue_row.dart';
import 'package:miru_alpha/ui/features/download/widget/download_library_row.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_empty_state.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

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
    required this.onCancelSlot,
    required this.onRestoreSlot,
    required this.onReorderQueue,
    required this.onRemoveBatch,
    required this.onRestoreBatch,
    this.onOpenPreferences,
    this.onBrowseExtensions,
    this.initialFilter = DownloadMediaFilter.all,
  });

  final DownloadsHubModel model;
  final DownloadMediaFilter initialFilter;
  final ValueChanged<DownloadMediaFilter> onFilterChanged;
  final VoidCallback onOpenQueue;

  /// Opens the queue's "Needs attention" tab — the banner's way to take
  /// the user to the failures it just named.
  final VoidCallback onOpenAttention;
  final VoidCallback onOpenLibrary;
  final ValueChanged<DownloadLibraryEntry> onOpenEntry;
  final VoidCallback onRetryAll;
  final VoidCallback onPauseAll;
  final ValueChanged<DownloadSlotItem> onToggleSlot;
  final ValueChanged<DownloadSlotItem> onCancelSlot;

  /// Puts a cancelled active slot back (the undo path). Cancelling a running
  /// download throws away the bytes already fetched, so it goes through the
  /// same forgiving toast the queue rows use.
  final ValueChanged<DownloadSlotItem> onRestoreSlot;
  final void Function(int oldIndex, int newIndex) onReorderQueue;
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = useState(initialFilter);
    // The hub carries the same search field as its sibling tab (Favorites),
    // so the two tabs read as one app. It filters every section by title.
    final query = useState('');

    void removeBatch(DownloadQueueBatch batch) {
      onRemoveBatch(batch);
      showUndoToast(
        title: 'download.undo_removed_batch'.i18n.fill({'title': batch.title}),
        icon: FLucideIcons.trash2,
        onUndo: () => onRestoreBatch(batch),
      );
    }

    // The search filters by title across all three sections, so one
    // term narrows the whole hub rather than just the list under it.
    final needle = query.value.trim().toLowerCase();
    bool matchesTitle(String title) =>
        needle.isEmpty || title.toLowerCase().contains(needle);

    final slots = model.slots
        .where(
          (s) => _matches(s.category, filter.value) && matchesTitle(s.title),
        )
        .toList();
    final queue = model.queue
        .where(
          (b) => _matches(b.category, filter.value) && matchesTitle(b.title),
        )
        .toList();
    final queuedUnits = queue.fold<int>(0, (sum, b) => sum + b.count);
    final library = model.recentOffline
        .where(
          (e) => _matches(e.category, filter.value) && matchesTitle(e.title),
        )
        .toList();

    // Is the downloads area GLOBALLY empty — nothing running, nothing
    // queued, nothing saved — or merely empty under the current filter or
    // search term?
    //
    // The two cases need different screens. A globally empty area has
    // nothing to filter, so the search field, the chip rail, the status
    // strip and the three section headers are all dead weight: they spend
    // the whole viewport saying there is no content while offering buttons
    // ("Resume all", "Full Queue", "Offline Library") that have nothing to
    // act on. A filtered-empty area, by contrast, still HAS content on the
    // screen — the user just narrowed it — so it keeps its chrome and says
    // why the section is empty.
    final globallyEmpty =
        model.slots.isEmpty &&
        model.queue.isEmpty &&
        model.recentOffline.isEmpty &&
        model.attentionCount == 0;

    return MiruScaffold.mobile(
      childPad: false,
      sliverHeaders: [
        // The hub is a BOTTOM-NAV TAB, so its title bar is the Favorite
        // tab's: the shared SnapSheetHeader with the big 28px bold title,
        // no back chevron (a tab has nowhere to go back to), and the bar
        // collapsing away on scroll like its sibling tab does.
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
                onPress: onOpenPreferences,
                // The glyph alone says nothing to a screen reader.
                semanticsLabel: 'download.open_preferences'.i18n,
                child: const Icon(FLucideIcons.slidersHorizontal),
              ),
            );
          },
        ),
      ],
      slivers: [
        // A GLOBALLY EMPTY downloads area owns the whole screen below the
        // title bar. The search field, the chip rail, the status strip and
        // the three section headers all go away, because with nothing
        // downloaded there is nothing to search, nothing to filter and
        // nothing for their buttons to act on — leaving them on showed
        // three separate empty cards stacked under three headers of dead
        // controls.
        //
        // A FILTERED-empty area is a different case: the screen still has
        // content behind the filter, so it keeps its chrome and says why
        // the visible slice is empty.
        if (globallyEmpty)
          DownloadsEmptyState(
            onBrowseExtensions:
                onBrowseExtensions ??
                () => showSimpleToast('download.empty_browse_extensions'.i18n),
          )
        else ...[
          // Tier 2: the search field, the same one the Favorites tab leads
          // with and the same shared `searchField` widget, so the two tabs
          // feel like one app rather than two.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: _HubSearchField(onChanged: (value) => query.value = value),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              // The app's shared chip rail — the Favorites tab's own shape:
              // scrolling pills, a divider, then a pinned action.
              child: AppChipRail(
                children: [
                  for (final facet in DownloadMediaFilter.values)
                    AppFilterPill(
                      label: DownloadMediaChips.labelFor(facet),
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
          // The guardrail readout and the attention alert share ONE card:
          // as two separate tiers they stacked the header five deep and
          // pushed the first section below the fold.
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              child: DownloadHubStatusCard(
                summary: model.guardrailSummary,
                freeSpace: model.freeSpaceText,
                waitingForNetwork: model.waitingForNetwork,
                onOpenPreferences: onOpenPreferences ?? () {},
                attentionTitle:
                    model.attentionCount > 0 &&
                        filter.value == DownloadMediaFilter.all
                    ? 'download.attention_title'.i18n.fill({
                        'count': '${model.attentionCount}',
                      })
                    : null,
                attentionSubtitle: model.attentionSubtitle,
                attentionSeries: model.attentionTitles,
                attentionCauses: model.attentionCauses,
                onRetryAll: onRetryAll,
                onOpenAttention: onOpenAttention,
              ),
            ),
          ),
          _downloadingSection(context, slots, filter.value),
          _upNextSection(
            context,
            queue,
            queuedUnits,
            onOpenQueue: onOpenQueue,
            onReorder: onReorderQueue,
            onRemove: removeBatch,
          ),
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

  Widget _downloadingSection(
    BuildContext context,
    List<DownloadSlotItem> slots,
    DownloadMediaFilter filter,
  ) {
    final running = slots.where((s) => !s.paused).length;
    // The section header only shows when the section has something in it.
    //
    // A header with a "Resume all" button over an empty section is a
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
            padding: const EdgeInsets.fromLTRB(8, 24, 8, 0),
            child: _helperLine(context, 'download.no_active_in_filter'.i18n),
          ),
        );
      }
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 24, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DownloadsSectionHeader(
              title: 'download.downloading'.i18n,
              meta: 'download.slots'.i18n.fill({
                'used': '$running',
                'total': '${model.maxSlots}',
              }),
              trailing: FButton(
                // "Pause all" is a BULK control over whatever is running,
                // so it is a secondary action, not the screen's primary
                // one. An outlined box made it read as a primary button
                // and put it in competition with the section title; a
                // ghost button keeps it tappable without the box.
                variant: .ghost,
                size: .sm,
                mainAxisSize: .min,
                onPress: onPauseAll,
                child: Text(
                  slots.any((s) => !s.paused)
                      ? 'download.pause_all'.i18n
                      : 'download.resume_all'.i18n,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Column(
              children: [
                for (final slot in slots) ...[
                  DownloadSlotCard(
                    item: slot,
                    onPause: () => onToggleSlot(slot),
                    onCancel: () => _cancelSlot(slot),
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
    required VoidCallback onOpenQueue,
    required void Function(int oldIndex, int newIndex) onReorder,
    required ValueChanged<DownloadQueueBatch> onRemove,
  }) {
    // The header only shows when there is something queued. A "Full Queue"
    // door over an empty queue is a control that cannot do anything.
    if (queue.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 24, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DownloadsSectionHeader(
              title: 'download.up_next'.i18n,
              meta: 'download.queued_count'.i18n.fill({
                'count': '$queuedUnits',
              }),
              // The whole header row is the door, so the tap target is the
              // title and its count rather than the narrow trailing label.
              onPress: onOpenQueue,
              // The door is a NAVIGATION affordance, not an action: the
              // user is going somewhere, not doing something to the items
              // on screen. So it is a ghost button — bare text plus a
              // chevron — rather than an outlined box. The outline made
              // it the heaviest thing in the row and put it in
              // competition with the section title it sits beside.
              //
              // The chevron is what makes it a door: the app's own
              // convention for a navigation affordance is a trailing
              // chevron (see global_search.dart's source rows).
              trailing: FButton(
                variant: .ghost,
                size: .sm,
                mainAxisSize: .min,
                onPress: onOpenQueue,
                suffix: const Icon(FLucideIcons.chevronRight, size: 14),
                // "View all" says what the control DOES; the header
                // beside it says WHAT it opens, and the header row is
                // itself the door. A destination name here ("Full Queue")
                // read as a section heading rather than as an action, and
                // "View all · Full Queue" was long enough to starve the
                // section title and truncate "Recent Offline" to
                // "Recent ...".
                child: Text('common.view_all_plain'.i18n),
              ),
            ),
            const SizedBox(height: 8),
            MiruCard(
              clipBehavior: Clip.antiAlias,
              child: ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                onReorderItem: onReorder,
                children: [
                  for (var i = 0; i < queue.length; i++)
                    DownloadQueueRow(
                      key: ValueKey(queue[i].id),
                      index: i,
                      // The badge shows the row's position in the WHOLE
                      // queue, not in the media-filtered slice: filtering
                      // hides rows, it does not renumber the queue.
                      rank: model.queue.indexWhere((b) => b.id == queue[i].id),
                      batch: queue[i],
                      onRemove: () => onRemove(queue[i]),
                      // The hub's "Up Next" is a PREVIEW: the queue itself
                      // is one tap away, and the preview is not where the
                      // user reorders. So the row drops its drag handle,
                      // which gave the text back the 36px the subtitle
                      // needed to stop truncating.
                      preview: true,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 24, 8, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DownloadsSectionHeader(
              title: 'download.recent_offline'.i18n,
              // The count lives in the HEADER, next to the section name —
              // the same place the queue's count lives. Both doors then
              // read as the same control ("View all >") instead of one
              // carrying a count and the other not.
              // The count is SERIES, and it says so: the library this
              // door opens says "3 series", and a hub that said "5 saved"
              // read as a contradiction once the user got there.
              meta: 'download.series_count'.i18n.fill({
                'count': '${model.libraryTotalCount}',
              }),
              // The whole header row is the door, for the same reason as
              // the queue's.
              onPress: onOpenLibrary,
              trailing: FButton(
                // A door, like the queue's: navigation, not action. A ghost
                // button keeps it lighter than the section title it sits
                // beside, so the row reads as one line rather than a title
                // fighting a button.
                variant: .ghost,
                size: .sm,
                mainAxisSize: .min,
                onPress: onOpenLibrary,
                suffix: const Icon(FLucideIcons.chevronRight, size: 14),
                child: Text('common.view_all_plain'.i18n),
              ),
            ),
            const SizedBox(height: 8),
            MiruCard(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < library.length; i++) ...[
                    DownloadLibraryRow(
                      entry: library[i],
                      onTap: () => onOpenEntry(library[i]),
                    ),
                    if (i != library.length - 1) const FDivider(),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A line of muted helper text, with no card around it.
  ///
  /// It replaces the old empty-panel cards: a bordered box around the words
  /// "nothing here" is visual noise for a section that has no content, and
  /// the border is what made the empty hub read as three broken boxes.
  Widget _helperLine(BuildContext context, String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: context.theme.typography.body.xs.copyWith(
          color: context.theme.colors.mutedForeground,
        ),
      ),
    );
  }
}

/// The hub's search field: the same shared `searchField` the Favorites tab
/// and the other downloads screens use, so the field's height, corner radius,
/// icon and clear button are identical everywhere rather than re-styled per
/// screen.
class _HubSearchField extends HookWidget {
  const _HubSearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    return searchField(
      controller: controller,
      hint: 'download.search_hub'.i18n,
      onChange: onChanged,
      onSubmit: (_) {},
    );
  }
}
