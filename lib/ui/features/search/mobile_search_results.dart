import 'dart:math' as math;

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/search/global_search_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/search/widget/extension_load_status.dart';
import 'package:miru_alpha/ui/features/search/widget/search_forui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// Subsystem logger for the relevance prefetch, so a live run can be read off
/// [MiruLog] instead of guessed at.
final _searchFetchLog = Logger('${logger.name}.searchFetch');

/// How few hits may still be below the reader before the next page is bought:
/// the prefetch trigger, measured in items rather than pixels, so a long list
/// and a short one keep the same runway ahead of the reader.
const int kPrefetchUnseenThreshold = 10;

/// Relevance grid: 3 columns, 8 between columns, 16 between rows. Row maths
/// and the grid delegate both read these, so "how much is still unseen" can
/// never drift away from the layout it is computed from.
const int kSearchGridColumns = 3;
const double kSearchGridColumnGap = 8;
const double kSearchGridRowGap = 16;

/// Shelf poster width on the By-source rails.
const double _railPosterWidth = 112;

/// Height of a poster: 2:3 cover + title (2 lines) + one meta line, from
/// the live text scale so 1.3x text never clips.
double searchPosterExtent(BuildContext context, double width) {
  final body = context.theme.typography.body;
  final scaler = MediaQuery.textScalerOf(context);
  return width * 3 / 2 +
      8 +
      scaler.scale(body.xs.fontSize ?? 14) * 1.3 * 2 +
      4 +
      scaler.scale(body.xs2.fontSize ?? 12) * 1.4 +
      4;
}

/// `/search/input` once a query is submitted: status (count + sort +
/// progress), the All results / By source switch, then the results.
class MobileSearchResultsBody extends HookConsumerWidget {
  const MobileSearchResultsBody({
    super.key,
    required this.query,
    this.onEditSearch,
  });

  final String query;

  /// Back to the field with the query kept (empty state's action).
  final VoidCallback? onEditSearch;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageProvider);
    final aggregate = ref.watch(globalSearchAggregateProvider);

    final entries = useMemoized(
      () => orderGlobalResults(aggregate.entries, state.sort, query),
      [aggregate, state.sort, query],
    );

    if (aggregate.total == 0) {
      return _EmptyState(
        icon: FLucideIcons.puzzle,
        title: state.scopeMode == SearchScopeMode.pinned
            ? 'search.no_pinned'.i18n
            : 'extension.no_extensions_installed'.i18n,
      );
    }
    if (entries.isEmpty && !aggregate.isPending && aggregate.failed.isEmpty) {
      return _EmptyState(
        icon: FLucideIcons.searchX,
        title: 'search.no_matches_title'.i18n.fill({'query': query}),
        body: 'search.no_matches_body'.i18n.fill({
          'count': '${aggregate.total}',
        }),
        action: onEditSearch == null
            ? null
            : FButton(
                mainAxisSize: .min,
                prefix: const Icon(FLucideIcons.pencil),
                onPress: onEditSearch,
                child: Text('search.edit_search'.i18n),
              ),
      );
    }

    final byExtension = state.resultsViewMode == ResultsViewMode.byExtension;

    // Siblings of each hit inside its own source, so the detail page's
    // previous/next navigation stays inside one extension's result list.
    final bySource = <String, List<GlobalSearchEntry>>{};
    for (final entry in entries) {
      bySource.putIfAbsent(entry.meta.packageName, () => []).add(entry);
    }

    // Prefetch, like the single-extension page: no Load-more button, and not a
    // scroll-to-the-bottom trigger either — the next page is bought when fewer
    // than [kPrefetchUnseenThreshold] hits are still below the reader, and the
    // hits on the wire sit behind skeleton cards.
    //
    // `hasMore` deliberately reads false while a request is out (a page that
    // settles empty is what stops a source), so `isPending` is what keeps the
    // skeletons painted during the wait (first page included).
    final showSkeletons =
        !byExtension && (aggregate.hasMore || aggregate.isPending);

    // Pages currently on the wire; the allocation latch compares against it.
    final depth = ref.watch(globalSearchPagesProvider);

    // One allocation per settled state: set when a page is bought, dropped
    // once that fetch is visibly under way, once the depth moves under us
    // (pull-to-refresh / reset rewinding it), or once hits arrive without the
    // pending state having been observed (a cached page). Without the latch a
    // scroll tick and the settle check can both ask for the same page.
    final latchedDepth = useRef<Map<String, int>?>(null);
    final latchedEntries = useRef(-1);
    final sawPending = useRef(false);
    useEffect(() {
      void clearLatch() {
        latchedDepth.value = null;
        latchedEntries.value = -1;
      }

      if (aggregate.isPending) {
        sawPending.value = true;
        clearLatch();
        return null;
      }
      if (sawPending.value || latchedEntries.value != entries.length) {
        sawPending.value = false;
        clearLatch();
        return null;
      }
      if (latchedDepth.value != null && !mapEquals(latchedDepth.value, depth)) {
        clearLatch();
      }
      return null;
    }, [aggregate, depth, entries.length]);

    // Width of the grid the reader scrolls: the LayoutBuilder at the bottom
    // writes it during layout, before the post-frame check reads it.
    final gridWidth = useRef(0.0);
    final loggedAt = useRef(DateTime(2000));

    final scrollController = useScrollController();

    double cellWidth(double width) =>
        (width - kSearchGridColumnGap * (kSearchGridColumns - 1)) /
        kSearchGridColumns;

    void prefetch() {
      if (!context.mounted) return;
      if (latchedDepth.value != null) return;
      if (byExtension) return;
      if (aggregate.isPending || !aggregate.hasMore) return;
      if (entries.isEmpty) return;
      if (!scrollController.hasClients || gridWidth.value <= 0) return;

      // Hits still below the fold: rows on screen (from the scroll offset) ×
      // the grid's columns, against everything that has arrived.
      final position = scrollController.position;
      final rowHeight =
          searchPosterExtent(context, cellWidth(gridWidth.value)) +
          kSearchGridRowGap;
      final rowsShown =
          ((position.pixels + position.viewportDimension) / rowHeight).ceil();
      final seen = math.min(entries.length, rowsShown * kSearchGridColumns);
      final unseen = entries.length - seen;
      final now = DateTime.now();
      if (now.difference(loggedAt.value).inMilliseconds > 500) {
        loggedAt.value = now;
        _searchFetchLog.fine(
          'px=${position.pixels.toStringAsFixed(0)} '
          'vp=${position.viewportDimension.toStringAsFixed(0)} '
          'rows=$rowsShown seen=$seen unseen=$unseen '
          'latched=${latchedDepth.value} pending=${aggregate.isPending} '
          'more=${aggregate.hasMore}',
        );
      }
      if (unseen >= kPrefetchUnseenThreshold) return;

      // Buffer is running dry: the predictor picks who refills it.
      final pkg = pickNextFetchPackage(aggregate, query);
      if (pkg == null) return;
      ref.read(globalSearchPagesProvider.notifier).loadMore(pkg);
      latchedDepth.value = ref.read(globalSearchPagesProvider);
      latchedEntries.value = entries.length;
      _searchFetchLog.info(
        'fire winner=$pkg depth=${latchedDepth.value} unseen=$unseen '
        'px=${position.pixels.toStringAsFixed(0)}',
      );
    }

    // Always-latest closure for the two listeners below: they are registered
    // once, but the state they read is rebuilt every frame.
    final runPrefetch = useRef<void Function()>(() {});
    runPrefetch.value = prefetch;

    useEffect(() {
      void onScroll() => runPrefetch.value();
      scrollController.addListener(onScroll);
      // Microtasks run after this frame's layout, so the grid width and the
      // scroll extents are real — the case where the grid is shorter than the
      // viewport and no scroll event will ever fire.
      Future.microtask(onScroll);
      return () => scrollController.removeListener(onScroll);
    }, [scrollController]);

    // A page landing has to re-check too: the reader may be sitting still.
    useEffect(() {
      Future.microtask(() => runPrefetch.value());
      return null;
    }, [aggregate, entries.length]);

    void retry(Iterable<String> packages) => ref
        .read(globalSearchPagesProvider.notifier)
        .retryFailed(packages, ref.read(searchPageProvider).query.trim());

    Widget box(Widget child) => SliverToBoxAdapter(child: child);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - kSearchGutter * 2;
        gridWidth.value = width;
        final cell = cellWidth(width);
        // skeletons finish the current row (a full row when it is complete)
        final skeletons =
            kSearchGridColumns - entries.length % kSearchGridColumns;

        final slivers = <Widget>[
          box(_StatusRow(count: entries.length, aggregate: aggregate)),
          box(const SizedBox(height: 8)),
          // slot always reserved: finishing never moves the content below
          box(
            FDeterminateProgress(
              value: aggregate.total == 0
                  ? 1
                  : aggregate.done / aggregate.total,
              semanticsLabel:
                  searchPlural(
                    'search.progress_sources',
                    aggregate.total,
                  ).i18n.fill({
                    'done': '${aggregate.done}',
                    'total': '${aggregate.total}',
                  }),
            ),
          ),
          box(const SizedBox(height: 16)),
          box(const _ViewTabs()),
          box(const SizedBox(height: 16)),
          if (byExtension)
            box(
              _BySource(
                entries: bySource,
                aggregate: aggregate,
                state: state,
                query: query,
                onRetry: retry,
              ),
            )
          else ...[
            if (aggregate.failed.isNotEmpty) ...[
              box(
                FAlert(
                  variant: .destructive,
                  style: SearchDeltas.alertBody(context),
                  icon: const Icon(FLucideIcons.circleAlert),
                  title: Text(
                    searchPlural(
                      'search.failed_title',
                      aggregate.failed.length,
                    ).i18n.fill({'count': '${aggregate.failed.length}'}),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(aggregate.failed.join(', ')),
                      const SizedBox(height: 8),
                      FButton(
                        variant: .outline,
                        mainAxisSize: .min,
                        prefix: const Icon(FLucideIcons.rotateCw),
                        onPress: () => retry(aggregate.failedPackages),
                        child: Text(
                          searchPlural(
                            'search.retry_sources',
                            aggregate.failedPackages.length,
                          ).i18n.fill({
                            'count': '${aggregate.failedPackages.length}',
                          }),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              box(const SizedBox(height: 16)),
            ],
            SliverGrid.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: kSearchGridColumns,
                crossAxisSpacing: kSearchGridColumnGap,
                mainAxisSpacing: kSearchGridRowGap,
                mainAxisExtent: searchPosterExtent(context, cell),
              ),
              itemCount: entries.length + (showSkeletons ? skeletons : 0),
              itemBuilder: (context, index) {
                if (index >= entries.length) return const _PosterSkeleton();
                final entry = entries[index];
                return _Poster(
                  entry: entry,
                  siblings: bySource[entry.meta.packageName]!,
                );
              },
            ),
          ],
          box(const SizedBox(height: 32)),
        ];

        final list = CustomScrollView(
          controller: scrollController,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: kSearchGutter),
              sliver: SliverMainAxisGroup(slivers: slivers),
            ),
          ],
        );

        // Pull-to-refresh wraps the vertical list. In By-source mode the
        // body nests horizontal rails, and EasyRefresh's indicator can't tell
        // the two scroll axes apart (its OverflowBox goes infinite), so that
        // mode refreshes from the field instead.
        if (byExtension) return list;

        return EasyRefresh(
          header: const ForuiHeader(),
          triggerAxis: Axis.vertical,
          onRefresh: () async {
            _searchFetchLog.info('pull-to-refresh');
            ref
                .read(globalSearchPagesProvider.notifier)
                .refresh(
                  ref.read(searchPageProvider).searchScopePackages.toList(),
                  query,
                );
          },
          child: list,
        );
      },
    );
  }
}

/// Count + sources answered, sort on the right (forui select: one value).
class _StatusRow extends ConsumerWidget {
  const _StatusRow({required this.count, required this.aggregate});

  final int count;
  final GlobalSearchAggregate aggregate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final sort = ref.watch(searchPageProvider.select((s) => s.sort));
    final notifier = ref.read(searchPageProvider.notifier);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text:
                        (count == 1
                                ? 'search.result_one'
                                : 'search.results_count')
                            .i18n
                            .fill({'count': '$count'}),
                    style: TextStyle(
                      color: colors.foreground,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  TextSpan(
                    text:
                        ' · ${searchPlural('search.progress_sources', aggregate.total).i18n.fill({'done': '${aggregate.done}', 'total': '${aggregate.total}'})}',
                  ),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: context.theme.typography.body.xs.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 148,
            child: FSelect<SearchSortMode>(
              control: FSelectControl.lifted(
                value: sort,
                onChange: (value) {
                  if (value != null) notifier.setSort(value);
                },
              ),
              items: {
                'search.sort_relevance'.i18n: SearchSortMode.relevance,
                'search.sort_latest'.i18n: SearchSortMode.latest,
                'search.sort_source_priority'.i18n:
                    SearchSortMode.sourcePriority,
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// All results / By source: forui tabs used as the switch only; the
/// content below is slivers (prefetch + pull-to-refresh need them).
class _ViewTabs extends ConsumerWidget {
  const _ViewTabs();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(searchPageProvider.select((s) => s.resultsViewMode));
    final notifier = ref.read(searchPageProvider.notifier);
    return FTabs(
      style: SearchDeltas.tabs(context),
      control: FTabControl.lifted(
        index: mode == ResultsViewMode.byExtension ? 1 : 0,
        onChange: (index) => notifier.setResultsViewMode(
          index == 1 ? ResultsViewMode.byExtension : ResultsViewMode.relevance,
        ),
      ),
      children: [
        FTabEntry(
          label: Text('search.tab_all_results'.i18n),
          child: const SizedBox.shrink(),
        ),
        FTabEntry(
          label: Text('search.tab_by_source'.i18n),
          child: const SizedBox.shrink(),
        ),
      ],
    );
  }
}

/// One shelf per source with hits (header + rail), then the sources still
/// searching or failed, then the ones that came back empty. Finished shelves
/// stay above the open rows, so a source finishing never moves them.
class _BySource extends StatelessWidget {
  const _BySource({
    required this.entries,
    required this.aggregate,
    required this.state,
    required this.query,
    required this.onRetry,
  });

  final Map<String, List<GlobalSearchEntry>> entries;
  final GlobalSearchAggregate aggregate;
  final SearchPageState state;
  final String query;
  final void Function(Iterable<String> packages) onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final metas = {for (final m in state.metaData) m.packageName: m};
    final pending = [
      for (final pkg in aggregate.pendingPackages)
        if (!entries.containsKey(pkg) && metas[pkg] != null) metas[pkg]!,
    ];
    final failed = [
      for (final pkg in aggregate.failedPackages)
        if (metas[pkg] != null) metas[pkg]!,
    ];
    final empty = [
      for (final pkg in state.searchScopePackages)
        if (!entries.containsKey(pkg) &&
            !aggregate.pendingPackages.contains(pkg) &&
            !aggregate.failedPackages.contains(pkg) &&
            metas[pkg] != null)
          metas[pkg]!.name,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final shelf in entries.values) ...[
          FItem(
            style: SearchDeltas.flushItem,
            prefix: _SourceAvatar(meta: shelf.first.meta),
            title: Text(shelf.first.meta.name),
            subtitle: Text(
              searchPlural('search.source_results', shelf.length).i18n.fill({
                'kind': _kind(shelf.first.meta.type),
                'count': '${shelf.length}',
              }),
            ),
            suffix: const Icon(FLucideIcons.chevronRight),
            onPress: () => _openSource(context, shelf.first.meta, query),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: searchPosterExtent(context, _railPosterWidth),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: shelf.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: kSearchGridColumnGap),
              itemBuilder: (context, index) => SizedBox(
                width: _railPosterWidth,
                child: _Poster(
                  entry: shelf[index],
                  siblings: shelf,
                  showSource: false,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
        for (final meta in pending)
          FItem(
            style: SearchDeltas.flushItem,
            prefix: _SourceAvatar(meta: meta),
            title: Text(meta.name),
            subtitle: Text(
              'search.source_searching'.i18n.fill({'kind': _kind(meta.type)}),
            ),
            suffix: const FCircularProgress(),
          ),
        for (final meta in failed)
          FItem(
            style: SearchDeltas.flushCompactItem,
            prefix: Icon(FLucideIcons.circleAlert, color: t.colors.destructive),
            title: Text(meta.name),
            subtitle: Text('search.source_failed'.i18n),
            suffix: FButton(
              variant: .outline,
              mainAxisSize: .min,
              onPress: () => onRetry([meta.packageName]),
              child: Text('search.retry'.i18n),
            ),
          ),
        if (empty.isNotEmpty) ...[
          if (pending.isNotEmpty || failed.isNotEmpty)
            const SizedBox(height: 16),
          FAccordion(
            children: [
              FAccordionItem(
                title: Text(
                  searchPlural(
                    'search.no_results_in',
                    empty.length,
                  ).i18n.fill({'count': '${empty.length}'}),
                ),
                child: Text(
                  empty.join(', '),
                  style: t.typography.body.xs.copyWith(
                    color: t.colors.mutedForeground,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

String _kind(ExtensionType type) => switch (type) {
  ExtensionType.bangumi => 'search.tab_anime'.i18n,
  ExtensionType.manga => 'search.tab_manga'.i18n,
  ExtensionType.fikushon => 'search.tab_novel'.i18n,
  ExtensionType.all => 'search.all'.i18n,
};

/// The extension's own search page with the same keyword; a broken
/// extension shows its load error instead.
void _openSource(BuildContext context, ExtensionMeta meta, String query) {
  if (extensionLoadState(meta)?.failed ?? false) {
    showExtensionError(context, meta);
    return;
  }
  context.push(
    '/search/single',
    extra: SearchPageParam(meta: meta, query: query),
  );
}

class _SourceAvatar extends StatelessWidget {
  const _SourceAvatar({required this.meta});

  final ExtensionMeta meta;

  @override
  Widget build(BuildContext context) {
    final icon = meta.icon;
    return FAvatar.raw(
      size: 32,
      child: icon == null || icon.isEmpty
          ? Text(
              meta.name.isEmpty ? '?' : meta.name[0].toUpperCase(),
              style: context.theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w500,
              ),
            )
          : ClipOval(
              child: ImageWidget(
                imageUrl: icon,
                width: 32,
                height: 32,
                fit: BoxFit.cover,
              ),
            ),
    );
  }
}

/// Cover 2:3 + title (2 lines) under it + one meta line: no text over art.
/// [showSource] names the source in the flat grid; on a shelf the header
/// already does, so the line shows the item's own update text.
class _Poster extends StatelessWidget {
  const _Poster({
    required this.entry,
    required this.siblings,
    this.showSource = true,
  });

  final GlobalSearchEntry entry;
  final List<GlobalSearchEntry> siblings;
  final bool showSource;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final colors = t.colors;
    final item = entry.item;
    final meta = showSource ? entry.meta.name : item.update;
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: t.style.borderRadius.md,
      ),
      child: Center(
        child: Icon(
          FLucideIcons.image,
          size: 24,
          color: colors.mutedForeground,
        ),
      ),
    );

    return FTappable(
      semanticsLabel: '${item.title}, ${entry.meta.name}',
      onPress: () => context.push(
        '/search/single/detail',
        extra: DetailParam(
          meta: entry.meta,
          url: item.url,
          items: [for (final sibling in siblings) sibling.item],
          index: siblings.indexOf(entry),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: item.cover.isEmpty
                ? placeholder
                : ImageWidget(
                    imageUrl: item.cover,
                    fit: BoxFit.cover,
                    loadingChild: placeholder,
                    errChild: placeholder,
                  ),
          ),
          const SizedBox(height: 8),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.typography.body.xs.copyWith(
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            meta,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: t.typography.body.xs2.copyWith(
              color: colors.mutedForeground,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _PosterSkeleton extends StatelessWidget {
  const _PosterSkeleton();

  @override
  Widget build(BuildContext context) {
    final color = context.theme.colors.muted;
    final radius = context.theme.style.borderRadius.md;
    Widget bar(double factor) => FractionallySizedBox(
      widthFactor: factor,
      child: Container(
        height: 12,
        decoration: BoxDecoration(color: color, borderRadius: radius),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 2 / 3,
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, borderRadius: radius),
          ),
        ),
        const SizedBox(height: 8),
        bar(0.8),
        const SizedBox(height: 8),
        bar(0.5),
      ],
    );
  }
}

/// Centred empty state: icon, one line (+ optional body), one action.
class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: t.colors.mutedForeground),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: t.typography.body.md.copyWith(fontWeight: FontWeight.w500),
            ),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: t.typography.body.xs.copyWith(
                  color: t.colors.mutedForeground,
                ),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}
