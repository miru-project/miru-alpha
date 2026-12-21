import 'package:collection/collection.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/utils/core/source_colour.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';
import 'package:miru_alpha/ui/features/search/widget/directory_source_card.dart';
import 'package:miru_alpha/ui/features/search/widget/search_no_results.dart';
import 'package:miru_alpha/ui/features/search/widget/search_result_count_badge.dart';
import 'package:miru_alpha/ui/features/search/widget/search_source_section.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// Poster width inside a per-source rail. The rail's height derives from it, so
/// the text block is never clipped by a guessed rail height.
const double kSearchRailCardWidth = 186.0;

/// One scope provider snapshot with its source, for the flat view's merge.
class SourceResults {
  const SourceResults(this.meta, this.snapshot);

  final ExtensionMeta meta;
  final AsyncValue<List<ExtensionListItem>> snapshot;
}

/// The aggregated global results: a flat relevance grid or per-source rails.
class SearchResultsBody extends ConsumerWidget {
  const SearchResultsBody({super.key, required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageProvider);
    final scopePackages = state.searchScopePackages.toList();
    final metaData = state.metaData;

    if (scopePackages.isEmpty) {
      return Center(
        child: Text(
          'search.no_pinned'.i18n,
          style: context.theme.typography.body.sm.copyWith(
            color: context.theme.colors.mutedForeground,
          ),
        ),
      );
    }

    // Watching the exact providers the grouped view watches shares their
    // state, so counting here never triggers extra requests.
    final perSource = <SourceResults>[];
    for (final pkg in scopePackages) {
      final meta = metaData.where((ext) => ext.packageName == pkg).firstOrNull;
      if (meta == null) continue;
      perSource.add(
        SourceResults(
          meta,
          ref.watch(
            fetchExtensionSearchLatestProvider.call(pkg, 1, query: query),
          ),
        ),
      );
    }

    final isLoading = perSource.any((s) => s.snapshot.isLoading);
    final totalItems = perSource.fold<int>(
      0,
      (sum, s) => sum + (s.snapshot.value?.length ?? 0),
    );

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The page title stays static ("Search"); the results state names
          // itself here with the live count (no title-baseline shift).
          Row(
            children: [
              Text(
                'search.results_title'.i18n,
                style: context.theme.typography.body.xl.copyWith(
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(width: 8),
              const SearchResultCountBadge(),
              const Spacer(),
              // Clear Results: resets the query and scope back to the landing.
              FButton(
                variant: .ghost,
                size: .xs,
                mainAxisSize: .min,
                onPress: () {
                  final notifier = ref.read(searchPageProvider.notifier);
                  // An explicit clear is the user throwing these results away:
                  // drop the cached pages too, so re-running the same query
                  // queries the extensions again instead of replaying the
                  // lists just cleared.
                  clearSearchResultCache();
                  notifier.setQuery('');
                  notifier.setSpecificPackages(const {});
                  notifier.setScopeMode(SearchScopeMode.pinned);
                },
                prefix: const Icon(FLucideIcons.x, size: 14),
                child: Text('search.clear_results'.i18n),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (totalItems == 0 && !isLoading)
            SearchNoResults(
              query: query,
              onClear: () => ref.read(searchPageProvider.notifier).setQuery(''),
            )
          else if (state.resultsViewMode == ResultsViewMode.relevance)
            SearchFlatResults(perSource: perSource)
          else
            SearchSkeletonPulse(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final source in perSource)
                    SearchSourceSection(
                      key: ValueKey(source.meta.packageName),
                      source: source,
                      query: query,
                    ),
                ],
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// The flat view: all sources' first pages interleaved round-robin, so no
/// single source owns the first screen. Source-priority ordering sorts the
/// participating sources before the merge.
class SearchFlatResults extends ConsumerWidget {
  const SearchFlatResults({super.key, required this.perSource});

  final List<SourceResults> perSource;

  static const double _minTile = 168;
  static const double _gap = 16;
  static const double _rowGap = 20;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = perSource
        .where(
          (s) => s.snapshot.hasValue && (s.snapshot.value?.isNotEmpty ?? false),
        )
        .toList();
    final pending = perSource.where((s) => s.snapshot.isLoading).length;

    final sort = ref.watch(searchPageProvider.select((e) => e.sort));
    final sources = [...loaded];
    if (sort == SearchSortMode.sourcePriority) {
      sources.sort((a, b) => a.meta.name.compareTo(b.meta.name));
    }
    final maxLen = sources.isEmpty
        ? 0
        : sources
              .map((s) => s.snapshot.value!.length)
              .reduce((a, b) => a > b ? a : b);
    // round-robin merge; extensions repeat rows, dedupe by package+url
    final seen = <String>{};
    final flat = <(ExtensionListItem, ExtensionMeta)>[];
    for (var i = 0; i < maxLen; i++) {
      for (final source in sources) {
        final list = source.snapshot.value!;
        if (i >= list.length) continue;
        final key = '${source.meta.packageName}${list[i].url}';
        if (!seen.add(key)) continue;
        flat.add((list[i], source.meta));
      }
    }
    if (flat.isEmpty && pending == 0) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = ((constraints.maxWidth + _gap) / (_minTile + _gap))
            .floor()
            .clamp(2, 10);
        final tileW = (constraints.maxWidth - (columns - 1) * _gap) / columns;
        // still searching: finish the row, plus one row while nothing shows
        final rem = flat.length % columns;
        final skeletons = pending == 0
            ? 0
            : flat.isEmpty
            ? columns * 2
            : (rem == 0 ? columns : columns - rem);
        return SearchSkeletonPulse(
          child: Padding(
            // hover lift room for the first row
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: _gap,
              runSpacing: _rowGap,
              children: [
                for (final (item, meta) in flat)
                  DesktopResultCard(
                    key: ValueKey('${meta.packageName}${item.url}'),
                    width: tileW,
                    title: item.title,
                    cover: item.cover,
                    sourceLabel: meta.name,
                    typeLabel: directorySourceTypeLabel(meta.type),
                    sourceAccent: SourceColour.accentOf(meta.name),
                    onTap: () => context.push(
                      '/search/single/detail',
                      extra: DetailParam(meta: meta, url: item.url),
                    ),
                  ),
                for (var i = 0; i < skeletons; i++)
                  DesktopResultCardSkeleton(
                    key: ValueKey('skeleton-$i'),
                    width: tileW,
                    withMeta: true,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
