import 'dart:math' as math;

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/router/push_tab.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/search/global_search_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/search/widget/extension_load_status.dart';
import 'package:miru_alpha/ui/features/search/widget/search_forui.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/cover_island.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/ui/features/search/widget/search_page_header.dart';
import 'package:miru_alpha/utils/core/date_format.dart';
import 'package:miru_alpha/provider/home/favorite_lookup_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/search_tile.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// Subsystem logger for the relevance prefetch, so a live run can be read off
/// [MiruLog] instead of guessed at.
final _searchFetchLog = Logger('${logger.name}.searchFetch');

/// How few hits may still be below the reader before the next page is bought:
/// the prefetch trigger, measured in items rather than pixels, so a long list
/// and a short one keep the same runway ahead of the reader.
const int kPrefetchUnseenThreshold = 10;

/// Relevance grid: 3 columns on a phone, tiles of about that size on a
/// tablet; 8 between columns, 16 between rows. The layout and the "how much is
/// still unseen" estimate both read these.
int searchGridColumns(double width) => width < DeviceUtil.tabletSide
    ? 3
    : ((width + kSearchGridColumnGap) / 160).floor();
const double kSearchGridColumnGap = 8;
const double kSearchGridRowGap = 16;

/// Shelf poster width on the By-source rails.
const double _railPosterWidth = 112;

/// Title lines: seasons differ at the end of the name, two cut it off.
const int _titleLines = 3;

/// Height of a poster: 2:3 cover + [lines] of title + one [meta] line, from
/// the live text scale so 1.3x text never clips.
double searchPosterExtent(
  BuildContext context,
  double width, {
  bool meta = true,
  int lines = _titleLines,
}) {
  final body = context.theme.typography.body;
  final scaler = MediaQuery.textScalerOf(context);
  return width * 3 / 2 +
      8 +
      scaler.scale(body.xs.fontSize ?? 14) * 1.3 * lines +
      4 +
      (meta ? scaler.scale(body.xs2.fontSize ?? 12) * 1.4 + 4 : 0);
}

TextStyle _titleStyle(BuildContext context) => context.theme.typography.body.xs
    .copyWith(fontWeight: FontWeight.w600, height: 1.3);

/// Lines the longest of [entries]' titles takes at [width]: a shelf has one
/// height, and shouldn't hold room nobody uses.
int _linesNeeded(
  BuildContext context,
  Iterable<GlobalSearchEntry> entries,
  double width,
) {
  final style = DefaultTextStyle.of(context).style.merge(_titleStyle(context));
  final painter = TextPainter(
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: _titleLines,
  );
  var lines = 1;
  for (final entry in entries) {
    painter
      ..text = TextSpan(text: entry.item.title, style: style)
      ..layout(maxWidth: width);
    lines = math.max(lines, painter.computeLineMetrics().length);
    if (lines == _titleLines) break;
  }
  painter.dispose();
  return lines;
}

/// `/search/input` once a query is submitted: one pinned rail (sort, sources
/// with counts, grid / shelves), then the hits.
///
/// The rail's hairline is the progress bar while sources are answering, so
/// finishing neither leaves a bar behind nor moves the content.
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

    final all = useMemoized(
      () => orderGlobalResults(aggregate.entries, state.sort, query),
      [aggregate, state.sort, query],
    );
    // Source pill picked in the rail; dropped with its last hit.
    final pickedSource = useState<String?>(null);
    final source = all.any((e) => e.meta.packageName == pickedSource.value)
        ? pickedSource.value
        : null;
    final entries = source == null
        ? all
        : [
            for (final e in all)
              if (e.meta.packageName == source) e,
          ];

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
        !byExtension &&
        (source == null
            ? aggregate.hasMore || aggregate.isPending
            : aggregate.pendingPackages.contains(source) ||
                  (!aggregate.isPending && aggregate.sourceHasMore(source)));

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
        (width - kSearchGridColumnGap * (searchGridColumns(width) - 1)) /
        searchGridColumns(width);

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
          // Rows differ; two title lines is the usual one.
          searchPosterExtent(context, cellWidth(gridWidth.value), lines: 2) +
          kSearchGridRowGap;
      final rowsShown =
          ((position.pixels + position.viewportDimension) / rowHeight).ceil();
      final seen = math.min(
        entries.length,
        rowsShown * searchGridColumns(gridWidth.value),
      );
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
      final pkg = source == null
          ? pickNextFetchPackage(aggregate, query)
          : aggregate.sourceHasMore(source)
          ? source
          : null;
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
    }, [aggregate, entries.length, source]);

    void retry(Iterable<String> packages) => ref
        .read(globalSearchPagesProvider.notifier)
        .retryFailed(packages, ref.read(searchPageProvider).query.trim());

    // Another order or source is another list: start at its top.
    void toTop() {
      if (scrollController.hasClients) scrollController.jumpTo(0);
    }

    Widget box(Widget child) => SliverToBoxAdapter(child: child);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth - kSearchGutter * 2;
        gridWidth.value = width;
        final columns = searchGridColumns(width);
        final manySources = bySource.length > 1;
        final manyKinds = entries.map((e) => e.meta.type).toSet().length > 1;
        // skeletons finish the current row (a full row when it is complete)
        final skeletons = columns - entries.length % columns;
        final shown = entries.length + (showSkeletons ? skeletons : 0);

        final slivers = <Widget>[
          box(const SizedBox(height: 12)),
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
                _FailedRow(
                  names: aggregate.failed,
                  onRetry: () => retry(aggregate.failedPackages),
                ),
              ),
              box(const SizedBox(height: 12)),
            ],
            // Rows, not a grid: each is as tall as its own longest title.
            SliverList.separated(
              itemCount: (shown / columns).ceil(),
              separatorBuilder: (_, _) =>
                  const SizedBox(height: kSearchGridRowGap),
              itemBuilder: (context, row) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: kSearchGridColumnGap,
                children: [
                  for (var column = 0; column < columns; column++)
                    Expanded(
                      child: switch (row * columns + column) {
                        final i when i < entries.length => _Poster(
                          entry: entries[i],
                          siblings: bySource[entries[i].meta.packageName]!,
                          showSource: manySources,
                          showKind: manyKinds,
                        ),
                        final i when i < shown => const _PosterSkeleton(),
                        _ => const SizedBox.shrink(),
                      },
                    ),
                ],
              ),
            ),
          ],
          box(const SizedBox(height: 32)),
        ];

        final list = CustomScrollView(
          controller: scrollController,
          slivers: [
            SliverPersistentHeader(
              pinned: true,
              delegate: searchHeaderSliver(
                context,
                extent: kAppChipRailHeight + 6,
                child: _ResultsRail(
                  entries: all,
                  aggregate: aggregate,
                  source: source,
                  onSource: (value) {
                    context.theme.hapticFeedback.selectionClick();
                    pickedSource.value = value;
                    toTop();
                  },
                  onSorted: toTop,
                ),
              ),
            ),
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

/// Sort, then one pill per source with hits; grid / shelves pinned at the end.
class _ResultsRail extends ConsumerWidget {
  const _ResultsRail({
    required this.entries,
    required this.aggregate,
    required this.source,
    required this.onSource,
    required this.onSorted,
  });

  final List<GlobalSearchEntry> entries;
  final GlobalSearchAggregate aggregate;
  final String? source;
  final ValueChanged<String?> onSource;
  final VoidCallback onSorted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final sort = ref.watch(searchPageProvider.select((s) => s.sort));
    final shelves = ref.watch(
      searchPageProvider.select(
        (s) => s.resultsViewMode == ResultsViewMode.byExtension,
      ),
    );
    final notifier = ref.read(searchPageProvider.notifier);
    final counts = <String, int>{};
    final names = <String, String>{};
    for (final e in entries) {
      final pkg = e.meta.packageName;
      counts[pkg] = (counts[pkg] ?? 0) + 1;
      names[pkg] = e.meta.name;
    }
    // Most hits first; a tie falls back to the name.
    final sources = counts.keys.toList()
      ..sort((a, b) {
        final size = counts[b]!.compareTo(counts[a]!);
        return size != 0 ? size : names[a]!.compareTo(names[b]!);
      });

    // Everything came from one source: its pill says so, "All" would only
    // repeat it. Not while others may still answer.
    final onlyOne = sources.length == 1 && !aggregate.isPending;

    Future<void> pickSort() async {
      final dated = entries.any((e) => parseUpdateDate(e.item.update) != null);
      final picked = await showSearchOptionSheet<SearchSortMode>(
        context: context,
        title: 'search.sort_by'.i18n,
        selected: sort,
        options: [
          for (final mode in SearchSortMode.values)
            SearchOption(
              value: mode,
              label: searchSortLabel(mode),
              icon: searchSortIcon(mode),
              unavailable: mode == SearchSortMode.latest && !dated
                  ? 'search.sort_latest_none'.i18n
                  : null,
            ),
        ],
      );
      if (picked == null) return;
      notifier.setSort(picked.value);
      onSorted();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kSearchGutter),
      child: Stack(
        children: [
          AppChipRail(
            actionPadding: EdgeInsets.zero,
            action: FTappable(
              semanticsLabel: shelves
                  ? 'search.tab_all_results'.i18n
                  : 'search.tab_by_source'.i18n,
              onPress: () {
                context.theme.hapticFeedback.selectionClick();
                notifier.setResultsViewMode(
                  shelves
                      ? ResultsViewMode.relevance
                      : ResultsViewMode.byExtension,
                );
              },
              child: SizedBox(
                width: 44,
                height: 44,
                // Glyph on the covers' right edge, box reaching inwards.
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Icon(
                    shelves ? FLucideIcons.layoutGrid : FLucideIcons.rows3,
                    size: 18,
                    color: colors.foreground,
                  ),
                ),
              ),
            ),
            children: [
              Center(
                child: SearchPill(
                  label: searchSortLabel(sort),
                  leading: Icon(searchSortIcon(sort), size: 13),
                  icon: FLucideIcons.chevronDown,
                  selected: false,
                  onTap: pickSort,
                ),
              ),
              if (sources.isNotEmpty) ...[
                Center(
                  child: Container(width: 1, height: 20, color: colors.border),
                ),
                if (!onlyOne)
                  Center(
                    child: SearchPill(
                      label: 'search.all'.i18n,
                      count: entries.length,
                      selected: source == null,
                      onTap: () => onSource(null),
                    ),
                  ),
                for (final pkg in sources)
                  Center(
                    key: ValueKey(pkg),
                    child: SearchPill(
                      label: names[pkg]!,
                      count: counts[pkg],
                      selected: onlyOne || source == pkg,
                      // Tap again to clear.
                      onTap: () =>
                          onSource(onlyOne || source == pkg ? null : pkg),
                    ),
                  ),
              ],
            ],
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _ProgressHairline(aggregate: aggregate),
          ),
        ],
      ),
    );
  }
}

/// The rail's lower edge: fills while sources answer, then is just the edge.
class _ProgressHairline extends StatelessWidget {
  const _ProgressHairline({required this.aggregate});

  final GlobalSearchAggregate aggregate;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final value = aggregate.total == 0 ? 1.0 : aggregate.done / aggregate.total;
    return Semantics(
      label: searchPlural(
        'search.progress_sources',
        aggregate.total,
      ).i18n.fill({'done': '${aggregate.done}', 'total': '${aggregate.total}'}),
      child: SizedBox(
        height: 2,
        child: Stack(
          alignment: Alignment.bottomLeft,
          children: [
            Container(height: 0.5, color: colors.border),
            AnimatedOpacity(
              opacity: aggregate.isPending ? 1 : 0,
              duration: const Duration(milliseconds: 300),
              child: TweenAnimationBuilder(
                // Never empty: a sliver says it has started.
                tween: Tween(end: math.max(value, 0.06)),
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                builder: (context, value, _) => FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: value.toDouble(),
                  child: Container(height: 2, color: colors.primary),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Which sources failed, one line, one way out.
class _FailedRow extends StatelessWidget {
  const _FailedRow({required this.names, required this.onRetry});

  final List<String> names;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Row(
      children: [
        Icon(FLucideIcons.circleAlert, size: 16, color: t.colors.destructive),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${searchPlural('search.failed_title', names.length).i18n.fill({'count': '${names.length}'})} · ${names.join(', ')}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: t.typography.body.xs.copyWith(
              color: t.colors.mutedForeground,
            ),
          ),
        ),
        FButton(
          variant: .ghost,
          mainAxisSize: .min,
          onPress: onRetry,
          child: Text('search.retry'.i18n),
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
          SizedBox(
            height: searchPosterExtent(
              context,
              _railPosterWidth,
              meta: false,
              lines: _linesNeeded(context, shelf, _railPosterWidth),
            ),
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
          // + the header's own 8: more between sources than inside one.
          const SizedBox(height: 12),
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

void _openDetail(
  BuildContext context,
  GlobalSearchEntry entry,
  List<GlobalSearchEntry> siblings,
) => pushDetail(
  context,
  DetailParam(
    meta: entry.meta,
    url: entry.item.url,
    items: [for (final sibling in siblings) sibling.item],
    index: siblings.indexOf(entry),
  ),
);

/// Cover with Favorites' hairline and corners; fills its box.
class _Cover extends ConsumerWidget {
  const _Cover({required this.entry, this.kind = false});

  final GlobalSearchEntry entry;

  /// Says what it is, as Favorites' badge does.
  final bool kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.theme;
    final update = itemUpdateLabel(entry.item.update);
    final radius = t.style.borderRadius.md;
    final placeholder = ColoredBox(
      color: t.colors.muted,
      child: Center(
        child: Icon(
          FLucideIcons.image,
          size: 24,
          color: t.colors.mutedForeground,
        ),
      ),
    );
    return AspectRatio(
      aspectRatio: 2 / 3,
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (entry.item.cover.isEmpty)
              placeholder
            else
              ImageWidget(
                imageUrl: entry.item.cover,
                fit: BoxFit.cover,
                borderRadius: 0,
                loadingChild: placeholder,
                errChild: placeholder,
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: t.colors.border),
              ),
            ),
            if (kind)
              Positioned(
                top: 6,
                left: 6,
                child: CoverIsland(
                  icon: extensionTypeIcon(entry.meta.type),
                  label: _kind(entry.meta.type),
                ),
              ),
            if (watchIsFavorite(ref, entry.meta.packageName, entry.item.url))
              const Positioned(top: 6, right: 6, child: FavoriteMark()),
            if (update.isNotEmpty)
              Positioned(
                left: 6,
                right: 6,
                bottom: 6,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: CoverIsland(label: update, fontSize: 10),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Cover + title under it + one meta line: no text over art.
/// [showSource] names the source where hits are mixed. The update text sits
/// on the cover: many sources send none, and there it leaves no gap.
class _Poster extends StatelessWidget {
  const _Poster({
    required this.entry,
    required this.siblings,
    this.showSource = true,
    this.showKind = false,
  });

  final GlobalSearchEntry entry;
  final List<GlobalSearchEntry> siblings;
  final bool showSource;
  final bool showKind;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final item = entry.item;
    final update = itemUpdateLabel(item.update);
    return FTappable(
      semanticsLabel: [
        item.title,
        entry.meta.name,
        if (update.isNotEmpty) update,
      ].join(', '),
      onPress: () => _openDetail(context, entry, siblings),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OpenTitleMark(
            package: entry.meta.packageName,
            url: item.url,
            child: _Cover(entry: entry, kind: showKind),
          ),
          const SizedBox(height: 8),
          Text(
            item.title,
            maxLines: _titleLines,
            overflow: TextOverflow.ellipsis,
            style: _titleStyle(context),
          ),
          if (showSource) ...[
            const SizedBox(height: 4),
            Text(
              entry.meta.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.typography.body.xs2.copyWith(
                color: t.colors.mutedForeground,
                height: 1.4,
              ),
            ),
          ],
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
