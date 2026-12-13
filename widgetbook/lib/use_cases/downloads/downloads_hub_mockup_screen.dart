/// The hub's "Mockup" story: the SHIPPING `DownloadsHubView` over dummy
/// view-models shaped like the design reference (not provider fixtures).
///
/// Dummy data only — no providers. The view's callbacks are no-ops with a
/// toast where the real wiring would act, so a tap shows the control is
/// alive without dragging the story into the app's providers.
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/views/downloads_hub_view.dart';
import 'package:miru_alpha/ui/features/download/widget/download_prefs_sheet.dart';
import 'package:miru_alpha/ui/features/download/widget/download_switch_source_sheet.dart';
import 'package:miru_alpha/ui/features/download/widget/start_slot_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

String _cover(String seed) => 'https://picsum.photos/seed/$seed/240/360';

final List<DownloadSlotItem> _mockupSlots = [
  DownloadSlotItem(
    id: 'slot-1',
    title: 'One Piece',
    coverUrl: _cover('miru-onepiece'),
    unitLabel: 'Ep 1004',
    extLabel: 'Miruro',
    formatLabel: 'HLS · 1080p',
    progress: 0.65,
    metaText: '248 / 384 MB · 44s left',
    rateText: '5.6 MB/s',
    etaText: '44s left',
    unitTitle: 'A Gathering of New Powers',
    transferLabel: '112/172 segs · 2x',
    nextUnitLabel: 'Ep 1005 · 382 MB',
    batchDone: 12,
    batchTotal: 1012,
    // The design's backlog line names the series' running/queued pair —
    // next to the item's own "248 / 384 MB · 44s left", an unqualified
    // "N left" read as the same file's remainder (two raters made that
    // exact misreading).
    batchRemainingText: '1 active · 999 queued',
    // The design's switch ladder: Miruro -> HiAnime -> Comick.
    sourceOptions: const ['Miruro', 'HiAnime', 'Comick'],
    paused: false,
  ),
  DownloadSlotItem(
    id: 'slot-2',
    title: "Frieren: Beyond Journey's End",
    coverUrl: _cover('miru-frieren'),
    unitLabel: 'Ch 128',
    extLabel: 'MangaDex',
    formatLabel: 'CBZ',
    progress: 0.82,
    metaText: '28 / 34 pages · 12s left',
    rateText: '3.2 MB/s',
    etaText: '12s left',
    unitTitle: 'A Well-Earned Rest',
    transferLabel: '28 / 34 pages · 4 threads',
    nextUnitLabel: 'Ch 129 · 18 MB',
    batchDone: 4,
    batchTotal: 12,
    batchRemainingText: '1 active · 7 queued', // same backlog wording, slot 2
    sourceOptions: const ['MangaDex', 'Comick'],
    paused: false,
    category: proto.DownloadCategory.manga,
  ),
];

const List<DownloadQueueBatch> _mockupQueue = [
  DownloadQueueBatch(
    id: 'q-1',
    title: 'Solo Leveling',
    coverUrl: 'https://picsum.photos/seed/sololeveling/160/224',
    count: 18,
    sizeBytes: 6400000000,
    extLabel: '2 sources',
    formatLabel: 'MP4 · 1080p',
    paused: false,
    expanded: false,
    issues: 0,
    samples: [],
  ),
  DownloadQueueBatch(
    id: 'q-2',
    title: 'Delicious in Dungeon',
    coverUrl: 'https://picsum.photos/seed/dungeon/160/224',
    count: 42,
    sizeBytes: 651000000,
    extLabel: 'MangaDex',
    formatLabel: 'CBZ',
    paused: false,
    expanded: false,
    issues: 0,
    category: proto.DownloadCategory.manga,
    samples: [],
  ),
  DownloadQueueBatch(
    id: 'q-3',
    title: 'Re:ZERO -Starting Life in Another World-',
    coverUrl: 'https://picsum.photos/seed/rezero/160/224',
    count: 22,
    sizeBytes: 12100000000,
    extLabel: 'Miruro',
    formatLabel: 'HLS · 1080p',
    paused: false,
    expanded: false,
    issues: 0,
    samples: [],
  ),
  DownloadQueueBatch(
    id: 'q-4',
    title: 'Mushoku Tensei',
    coverUrl: 'https://picsum.photos/seed/mushoku/160/224',
    count: 6,
    sizeBytes: 112000000,
    extLabel: 'NovelFire',
    formatLabel: 'EPUB',
    paused: false,
    expanded: false,
    issues: 0,
    category: proto.DownloadCategory.novel,
    samples: [],
  ),
];

final List<DownloadLibraryEntry> _mockupLibrary = [
  DownloadLibraryEntry(
    id: 'lib-1',
    title: 'Solo Leveling',
    coverUrl: _cover('miru-solo'),
    extLabel: 'Miruro',
    extDisplay: 'Miruro',
    formatLabel: 'MP4 · 1080p',
    countLabel: '12 episodes',
    sizeBytes: 4200000000,
    category: proto.DownloadCategory.video,
  ),
  DownloadLibraryEntry(
    id: 'lib-2',
    title: 'Delicious in Dungeon',
    coverUrl: _cover('miru-dungeon'),
    extLabel: 'MangaDex',
    extDisplay: 'MangaDex',
    formatLabel: 'CBZ',
    countLabel: '97 chapters',
    sizeBytes: 1400000000,
    category: proto.DownloadCategory.manga,
  ),
  DownloadLibraryEntry(
    id: 'lib-3',
    title: 'Mushoku Tensei',
    coverUrl: _cover('miru-mushoku'),
    extLabel: 'NovelFire',
    extDisplay: 'NovelFire',
    formatLabel: 'EPUB',
    countLabel: '26 volumes',
    sizeBytes: 340000000,
    category: proto.DownloadCategory.novel,
  ),
];

final DownloadsHubModel _mockupModel = DownloadsHubModel(
  slots: _mockupSlots,
  queue: _mockupQueue,
  queueTotalCount: 1456,
  recentOffline: _mockupLibrary,
  libraryTotalCount: 6,
  guardrailSummary: 'Wi-Fi only · 1,456 queued',
  freeSpaceText: '42.1 GB free',
  // The design's second strip line, amber: the queue's estimate crosses
  // the free budget.
  guardrailNeededText: '~408.3 GB needed',
  guardrailTight: true,
  attentionCount: 2,
  attentionSubtitle: '1 expired HLS link · 1 rate-limited',
  attentionTitles: const ['Re:ZERO', 'Solo Leveling'],
  attentionCauses: const ['Link expired', 'Rate-limited'],
  maxSlots: 2,
);

/// The mockup story's screen: the real view over the dummy model, with every
/// mutation answered by a toast so the story shows the controls are wired
/// without mounting the app's providers.
class MockupDownloadsHub extends StatelessWidget {
  const MockupDownloadsHub({super.key});

  @override
  Widget build(BuildContext context) {
    void toast(String message) => showSimpleToast(message);
    return DownloadsHubView(
      model: _mockupModel,
      onFilterChanged: (_) {},
      onOpenQueue: ([_]) => toast('download.full_queue'.i18n),
      onOpenAttention: () => toast('download.attention_title'.i18n),
      onOpenLibrary: () => toast('download.offline_library'.i18n),
      onOpenEntry: (entry) => toast(entry.title),
      onRetryAll: () => toast('download.retry_all'.i18n),
      onPauseAll: () => toast('download.pause_all'.i18n),
      onToggleSlot: (slot) => toast(slot.title),
      onCancelSlot: (slot) =>
          toast('download.cancel_slot'.i18n.fill({'title': slot.title})),
      onRestoreSlot: (slot) => toast(
        'download.undo_cancelled_slot'.i18n.fill({'title': slot.title}),
      ),
      onReorderQueue: (oldIndex, newIndex) => toast(
        'download.moved_to_position'.i18n.fill({
          'title': '',
          'n': '${newIndex + 1}',
        }),
      ),
      onRemoveBatch: (batch) => toast(
        'download.undo_removed_batch'.i18n.fill({'title': batch.title}),
      ),
      onToggleBatch: null,
      // TRUE LOGIC, not a toast: the Up Next row's play starts the batch
      // through the same flow the app follows — a free slot promotes it
      // directly, both slots busy opens the choose-which-slot-to-replace
      // sheet over the hub, listing the story's own two occupants.
      onStartBatch: (batch, {String? displaceBatchId}) {
        final freeSlots = _mockupModel.maxSlots - _mockupSlots.length;
        if (freeSlots > 0) {
          toast(batch.title);
          return;
        }
        showStartSlotSheet(
          context,
          // Only the RUNNING cards are swappable occupants — the same
          // rule the live hub follows: a paused card holds no slot, and
          // listing it numbered the options past the cap.
          occupants: [
            for (var s = 0, slot = 0; s < _mockupSlots.length; s++)
              if (!_mockupSlots[s].paused)
                DownloadQueueBatch(
                  id: _mockupSlots[s].id,
                  title: _mockupSlots[s].title,
                  count: _mockupSlots[s].batchTotal,
                  sizeBytes: 0,
                  extLabel: _mockupSlots[s].extLabel,
                  formatLabel: _mockupSlots[s].formatLabel,
                  paused: false,
                  expanded: false,
                  issues: 0,
                  samples: const [],
                  slotNumber: ++slot,
                ),
          ],
          targetTitle: batch.title,
          extraTargets: 0,
          slotCapacity: _mockupModel.maxSlots,
          onSwapSlot: (displaceBatchId) => toast('pick: $displaceBatchId'),
          onQueueNext: () => toast('queue next'),
        );
      },
      onRestoreBatch: (batch) => toast(batch.title),
      onOpenPreferences: () => toast('download.open_preferences'.i18n),
      onBrowseExtensions: () => toast('download.empty_browse_extensions'.i18n),
      // The video slot ships EXPANDED, like the design reference's first
      // card — the expanded detail panel is one of the states the story
      // exists to judge.
      initialFilter: DownloadMediaFilter.all,
      initialExpandedSlotIds: {_mockupSlots.first.id},
    );
  }
}

/// The mockup with the switch-source sheet OPEN over it.
///
/// The hub's own switch gesture opens exactly this sheet (see
/// `downloads_hub_widgets.dart`), so the story mounts the shipping sheet
/// builder over the shipping view — one build path for the gesture and
/// for the catalog. The sheet opens in a post-frame callback, the same
/// way the app's gesture does, so the dump and the screenshot see it
/// fully presented.
class MockupDownloadsHubWithSwitchSheet extends HookWidget {
  const MockupDownloadsHubWithSwitchSheet({super.key});

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        // The story's FIRST slot, the way the card's play/pause switch
        // reaches it: the mockup's source ladder (Miruro → HiAnime →
        // Comick) with "Current source" on the running one.
        final slot = _mockupSlots.first;
        showSwitchSourceSheet(
          context,
          title: slot.title,
          current: slot.extLabel,
          options: slot.sourceOptions,
          onSwitched: (_) {},
        );
      });
      return null;
    }, const []);
    return const MockupDownloadsHub();
  }
}

/// The mockup with the start/replace sheet OPEN over it.
///
/// This is the sheet the Up Next row's play gesture opens when both slots
/// are busy: "Active downloads are full" — the occupant rows list the
/// story's two running slots and the queue-next option. Same build path
/// the hub's own play gesture takes (`showStartSlotSheet`).
class MockupDownloadsHubWithStartSheet extends HookWidget {
  const MockupDownloadsHubWithStartSheet({super.key});

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        showStartSlotSheet(
          context,
          // Only the RUNNING cards are swappable occupants — the same
          // rule the live hub follows: a paused card holds no slot, and
          // listing it numbered the options past the cap.
          occupants: [
            for (var s = 0, slot = 0; s < _mockupSlots.length; s++)
              if (!_mockupSlots[s].paused)
                DownloadQueueBatch(
                  id: _mockupSlots[s].id,
                  title: _mockupSlots[s].title,
                  count: _mockupSlots[s].batchTotal,
                  sizeBytes: 0,
                  extLabel: _mockupSlots[s].extLabel,
                  formatLabel: _mockupSlots[s].formatLabel,
                  paused: false,
                  expanded: false,
                  issues: 0,
                  samples: const [],
                  slotNumber: ++slot,
                ),
          ],
          targetTitle: _mockupQueue.first.title,
          extraTargets: 0,
          slotCapacity: _mockupModel.maxSlots,
          onSwapSlot: (_) {},
          onQueueNext: () {},
        );
      });
      return null;
    }, const []);
    return const MockupDownloadsHub();
  }
}

/// The mockup with the download preferences sheet OPEN over it.
///
/// Same build path as the app's `openPreferences` (`showDownloadPrefsSheet`
/// from the hub host), with the fixture's slot count and free-space line.
class MockupDownloadsHubWithPrefsSheet extends HookWidget {
  const MockupDownloadsHubWithPrefsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        showDownloadPrefsSheet(
          context,
          maxConcurrent: _mockupModel.maxSlots,
          onConcurrentChanged: (_) {},
        );
      });
      return null;
    }, const []);
    return const MockupDownloadsHub();
  }
}
