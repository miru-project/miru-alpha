import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/loading_state.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_downloads_model.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_queue_actions.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_queue_view.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_saved_view.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/download_tiles.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/desktop_library.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_panel.dart'
    show FilterToggleButton;
import 'package:miru_alpha/ui/features/setting/settings_dialog.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/download_rate.dart';
import 'package:miru_alpha/utils/download/size_format.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/store/settings_revision_provider.dart';

enum DownloadsTab { queue, saved }

/// Desktop Downloads: the queue (manager) and what is saved, one page.
class DesktopDownloadsPage extends HookConsumerWidget {
  const DesktopDownloadsPage({super.key, this.tab, this.filter, this.entry});

  /// Null picks the queue while something is in it.
  final DownloadsTab? tab;
  final QueueState? filter;

  /// `package|detailUrl` opened first.
  final String? entry;

  static const _gutter = 20.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(downloadProvider);
    return MiruScaffold.desktop(
      body: async.when(
        loading: () => const LoadingState(),
        error: (e, s) => Center(
          child: ErrorDisplay.grpc(
            err: e,
            stack: s,
            onRefresh: () => ref.invalidate(downloadProvider),
          ),
        ),
        data: (state) => Padding(
          padding: const EdgeInsets.fromLTRB(_gutter, 10, _gutter, 0),
          child: _Body(state: state, tab: tab, filter: filter, entry: entry),
        ),
      ),
    );
  }
}

class _Body extends HookConsumerWidget {
  const _Body({required this.state, this.tab, this.filter, this.entry});

  final DownloadState state;
  final DownloadsTab? tab;
  final QueueState? filter;
  final String? entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // cap and network policy live in the settings store
    ref.watch(settingsRevisionProvider);
    final notifier = ref.read(downloadProvider.notifier);
    final type = ref.watch(homeDashboardProvider.select((s) => s.type));
    final sizes =
        ref.watch(downloadSizesProvider).value ??
        const DownloadSizeIndex(byRow: {}, byGroup: {});

    // chosen once: finishing the last download must not switch the page
    final current = useState(
      tab ?? (state.active.isEmpty ? DownloadsTab.saved : DownloadsTab.queue),
    );
    final openEntry = useState(entry);
    final status = useState(filter);
    final search = useTextEditingController();
    final query = useValueListenable(search).text;
    final sort = useState(LibrarySort.newest);

    // the whole library, not its first page
    useEffect(() {
      if (state.hasMore && !state.isLoadingMoreHistory) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted) notifier.loadMoreHistory();
        });
      }
      return null;
    }, [state.page, state.hasMore, state.isLoadingMoreHistory]);

    final everything = queueEntries(state.active);
    final entries = queueEntries(state.active, type: type);
    final saved = useMemoized(
      () => savedTitles(state.history, sizes: sizes.byRow, type: type),
      [state.history, sizes, type],
    );
    final found = useMemoized(
      () => savedTitles(
        state.history,
        sizes: sizes.byRow,
        type: type,
        query: query,
        sort: sort.value,
      ),
      [state.history, sizes, type, query, sort.value],
    );

    final onQueue = current.value == DownloadsTab.queue;
    final running = [
      for (final e in everything)
        if (e.state == QueueState.downloading) e,
    ];

    void clear() {
      status.value = null;
      search.clear();
      ref.read(homeDashboardProvider.notifier).setType(ExtensionType.all);
    }

    final visible = [
      for (final e in entries)
        if (status.value == null || e.count(status.value!) > 0) e,
    ];

    final Widget content;
    if (onQueue && entries.isEmpty) {
      final hasSaved = saved.isNotEmpty;
      content = DesktopLibraryEmpty(
        icon: FLucideIcons.download,
        title: 'download.queue_idle_title'.i18n,
        body: 'download.queue_idle_body'.i18n,
        action: hasSaved ? 'download.view_saved'.i18n : 'home.explore'.i18n,
        onAction: () => hasSaved
            ? current.value = DownloadsTab.saved
            : context.go('/search'),
      );
    } else if (onQueue && visible.isEmpty) {
      content = _NoMatch(onClear: clear);
    } else if (onQueue) {
      content = DesktopQueueView(
        key: ValueKey(openEntry.value),
        entries: visible,
        initial: openEntry.value,
        data: QueueRowData(
          running: running,
          slots: notifier.maxConcurrent,
          rates: state.rates,
          covers: sizes.covers,
          sources: sizes.extensionNames,
          onOpenTitle: (e) => _openTitle(context, ref, e),
        ),
      );
    } else if (saved.isEmpty) {
      content = DesktopLibraryEmpty(
        icon: FLucideIcons.hardDriveDownload,
        title: 'download.empty_title'.i18n,
        body: 'download.saved_empty_body'.i18n,
        action: 'home.explore'.i18n,
        onAction: () => context.go('/search'),
      );
    } else if (found.isEmpty) {
      content = _NoMatch(onClear: clear);
    } else {
      content = DesktopSavedView(
        titles: found,
        sizes: sizes,
        initial: entry,
        queued: {for (final e in everything) e.id: e.tasks.length},
        onShowQueue: (id) {
          status.value = null;
          openEntry.value = id;
          current.value = DownloadsTab.queue;
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(state: state, running: running),
        const SizedBox(height: 16),
        _Toolbar(
          tabs: MiruSegmentedControl<DownloadsTab>(
            segments: [
              MiruSegment(
                value: DownloadsTab.queue,
                label: _counted(
                  'download.tab_queue_short',
                  entries.fold(0, (n, e) => n + e.tasks.length),
                ),
              ),
              MiruSegment(
                value: DownloadsTab.saved,
                label: _counted(
                  'download.tab_saved_short',
                  saved.fold(0, (n, t) => n + t.rows.length),
                ),
              ),
            ],
            selected: current.value,
            onSelected: (v) => current.value = v,
            selectedVariant: .secondary,
            intrinsicWidth: true,
          ),
          tools: onQueue
              ? _QueueTools(
                  entries: entries,
                  status: status.value,
                  onStatus: (s) => status.value = status.value == s ? null : s,
                )
              : saved.isEmpty
              ? const SizedBox.shrink()
              : _SavedTools(
                  search: search,
                  sort: sort.value,
                  onSort: (v) => sort.value = v,
                ),
        ),
        if (onQueue && state.waitingForNetwork) ...[
          const SizedBox(height: 12),
          FAlert(
            icon: const Icon(FLucideIcons.wifiOff),
            title: Text('download.held_title'.i18n),
            subtitle: Text('download.held_body'.i18n),
          ),
        ],
        const SizedBox(height: 12),
        Expanded(child: content),
      ],
    );
  }

  /// Episodes everywhere, like the sidebar's badge.
  static String _counted(String key, int n) =>
      n == 0 ? key.i18n : '${key.i18n} · $n';

  static void _openTitle(BuildContext context, WidgetRef ref, QueueEntry e) {
    final meta = ref
        .read(extensionPageProvider)
        .metaData
        .where((m) => m.packageName == e.package)
        .firstOrNull;
    final url = e.tasks.first.detailUrl;
    if (meta == null || url.isEmpty) {
      showSimpleToast('common.package_not_found'.i18n);
      return;
    }
    openDetail(context, meta, url);
  }
}

/// Tabs, then the tab's tools; a narrow window gives each its own line.
class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.tabs, required this.tools});

  final Widget tabs;
  final Widget tools;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => box.maxWidth < 760
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [tabs, tools],
          )
        : Row(
            spacing: 16,
            children: [
              tabs,
              Expanded(child: tools),
            ],
          ),
  );
}

class _NoMatch extends StatelessWidget {
  const _NoMatch({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => DesktopLibraryEmpty(
    icon: FLucideIcons.listFilter,
    title: 'common.no_results'.i18n,
    body: 'history_tools.no_match_hint'.i18n,
    action: 'favorite.clear_filters'.i18n,
    onAction: onClear,
  );
}

/// Title, what the page is doing in one line, page-wide actions.
class _Header extends ConsumerWidget {
  const _Header({required this.state, required this.running});

  final DownloadState state;
  final List<QueueEntry> running;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = QueueActions(context, ref);
    final going = state.active.any(
      (t) => switch (queueStateOf(t.status)) {
        QueueState.downloading || QueueState.waiting => true,
        _ => false,
      },
    );
    final held = state.active.any(
      (t) => queueStateOf(t.status) == QueueState.paused,
    );
    final rate = totalRate(state.rates, running);
    final used = state.storageStats?.totalBytes.toInt() ?? 0;
    final folder = MiruSettings.getSettingSync<String>(SettingKey.downloadPath);
    return Row(
      children: [
        Expanded(
          child: DesktopLibraryHeader(
            title: 'download.page_title'.i18n,
            count: [
              if (rate > 0) formatDownloadRate(rate),
              if (used > 0)
                'download.guardrail_used'.i18n.fill({
                  'size': formatBytes(used),
                }),
            ].join(' · '),
          ),
        ),
        if (going || held) ...[
          FButton(
            size: .sm,
            variant: .outline,
            mainAxisSize: .min,
            prefix: Icon(going ? FLucideIcons.pause : FLucideIcons.play),
            onPress: () => going
                ? actions.pause(state.active)
                : actions.resume(state.active),
            child: Text(
              (going ? 'download.pause_all' : 'download.resume_all').i18n,
            ),
          ),
          const SizedBox(width: 8),
        ],
        if (folder.isNotEmpty)
          FTooltip(
            tipBuilder: (_, _) => Text('download.open_folder'.i18n),
            child: FButton.icon(
              variant: .ghost,
              size: .sm,
              semanticsLabel: 'download.open_folder'.i18n,
              onPress: () async {
                if (!await openDownloadFile(folder)) {
                  showSimpleToast('download.open_folder_failed'.i18n);
                }
              },
              child: const Icon(FLucideIcons.folderOpen),
            ),
          ),
        FTooltip(
          tipBuilder: (_, _) => Text('download.open_preferences'.i18n),
          child: FButton.icon(
            variant: .ghost,
            size: .sm,
            semanticsLabel: 'download.open_preferences'.i18n,
            onPress: () => showSettingsDialog(context, section: .download),
            child: const Icon(FLucideIcons.settings2),
          ),
        ),
      ],
    );
  }
}

/// Status filters (only while there is a choice) and the one-press retry.
class _QueueTools extends ConsumerWidget {
  const _QueueTools({
    required this.entries,
    required this.status,
    required this.onStatus,
  });

  final List<QueueEntry> entries;
  final QueueState? status;
  final ValueChanged<QueueState> onStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final counts = {
      for (final s in QueueState.values)
        s: entries.fold(0, (n, e) => n + e.count(s)),
    }..removeWhere((s, n) => n == 0 && s != status);
    final failed = [
      for (final e in entries)
        for (final t in e.tasks)
          if (queueStateOf(t.status) == QueueState.failed) t,
    ];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (counts.length > 1 || status != null)
          for (final MapEntry(key: s, value: n) in counts.entries)
            FilterToggleButton(
              label:
                  '${switch (s) {
                    QueueState.downloading => 'download.status.downloading',
                    QueueState.waiting => 'download.status_waiting',
                    QueueState.paused => 'download.status.paused',
                    QueueState.failed => 'download.status.failed',
                  }.i18n} · $n',
              selected: status == s,
              onPress: () => onStatus(s),
            ),
        if (failed.isNotEmpty)
          FButton(
            size: .sm,
            variant: .ghost,
            mainAxisSize: .min,
            prefix: const Icon(FLucideIcons.rotateCw),
            onPress: () => QueueActions(context, ref).retry(failed),
            child: Text('download.retry_all'.i18n),
          ),
      ],
    );
  }
}

class _SavedTools extends StatelessWidget {
  const _SavedTools({
    required this.search,
    required this.sort,
    required this.onSort,
  });

  final TextEditingController search;
  final LibrarySort sort;
  final ValueChanged<LibrarySort> onSort;

  @override
  Widget build(BuildContext context) {
    Widget glyph(IconData icon) => Padding(
      padding: const EdgeInsetsDirectional.only(start: 10),
      child: Icon(icon, size: 14, color: context.theme.colors.mutedForeground),
    );
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        SizedBox(
          width: 280,
          child: FTextField(
            size: .sm,
            clearable: (v) => v.text.isNotEmpty,
            control: .managed(controller: search),
            hint: 'download.search_saved'.i18n,
            prefixBuilder: (_, _, _) => glyph(FLucideIcons.search),
          ),
        ),
        SizedBox(
          width: 160,
          child: FSelect<LibrarySort>(
            items: {for (final s in LibrarySort.values) s.label: s},
            control: .lifted(
              value: sort,
              onChange: (v) {
                if (v != null) onSort(v);
              },
            ),
            size: .sm,
            prefixBuilder: (_, _, _) => glyph(FLucideIcons.arrowUpDown),
          ),
        ),
      ],
    );
  }
}
