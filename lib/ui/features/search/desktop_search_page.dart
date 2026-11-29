import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/search/widget/pinned_extensions_strip.dart';
import 'package:miru_alpha/ui/features/search/widget/search_dir_view_toggle.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/ui/features/search/widget/search_history_chip.dart';
import 'package:miru_alpha/ui/features/search/widget/search_results_body.dart';
import 'package:miru_alpha/ui/features/search/widget/search_results_rail.dart';
import 'package:miru_alpha/ui/features/search/widget/search_scope_control.dart';
import 'package:miru_alpha/ui/features/search/widget/search_sources_directory.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Shared gutter with the desktop home dashboard.
const _kGutter = 28.0;

/// Desktop `/search` tab: a two-state page. Empty query = the source manager
/// (history shortcuts, facet rail, source card grid); a query = the global
/// search (scope rail + flat/grouped results). Desktop-layout exclusive — the
/// mobile tab keeps its slivers.
///
/// This widget only composes the chrome; the directory, the results body and
/// each control live in their own files under `widget/`.
class DesktopSearchPage extends HookConsumerWidget {
  const DesktopSearchPage({super.key, this.search});

  final String? search;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(searchPageProvider.select((e) => e.query));
    final history = ref.watch(searchPageProvider.select((e) => e.history));

    // Seed the query from a deep link (top-bar popup, /search?q=). The
    // mutation is deferred: hooks run effects inside the build phase and a
    // provider write there throws.
    useEffect(() {
      // The desktop page opens on grouped per-source results; the mobile tab
      // keeps the relevance default, so this is set here rather than in the
      // provider's initial state.
      Future.microtask(
        () => ref
            .read(searchPageProvider.notifier)
            .setResultsViewMode(ResultsViewMode.byExtension),
      );
      final q = search;
      if (q != null && q.isNotEmpty) {
        Future.microtask(
          () => ref.read(searchPageProvider.notifier).setQuery(q),
        );
      }
      return null;
    }, [search]);

    final controller = useTextEditingController(text: query);
    // The grid/list switch sits in the title row, so its state lives here and
    // is handed down to the directory.
    final viewMode = useState<SearchDirViewMode>(SearchDirViewMode.grid);
    // Feeds the collapsing title: whichever body is mounted (directory or
    // results) reports its scroll offset, so the title folds away as it
    // scrolls — the desktop counterpart of the mobile tab's title sliver.
    final titleFold = useValueNotifier(0.0);
    useEffect(() {
      // External query changes (history chip, deep link) re-sync the field.
      if (controller.text != query) controller.text = query;
      return null;
    }, [query]);

    final activeSource = ref.watch(
      searchPageProvider.select((e) {
        if (e.scopeMode != SearchScopeMode.specific) return null;
        if (e.specificPackages.length != 1) return null;
        return e.specificPackages.single;
      }),
    );
    final scopeMode = ref.watch(searchPageProvider.select((e) => e.scopeMode));

    return ColoredBox(
      color: context.theme.colors.background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(_kGutter, 22, _kGutter, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The body's scroll folds this block away (title, subtitle and the
            // grid/list switch); the field, filters and status tabs sit outside
            // it, so every control stays reachable while the list moves.
            CollapsingPageTitle(
              offset: titleFold,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    // Plain Text, not Flexible: a Flexible here shares flex 1
                    // with the subtitle's Expanded below, so the two split the
                    // free space and the right-hand toggle stopped short of the
                    // row's edge.
                    Text(
                      'common.search'.i18n,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.theme.typography.body.xl3.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SmallBadge(
                      label: 'search.active_sources'.i18n.fill({
                        'count':
                            '${ref.watch(searchPageProvider).visibleMetaData.length}',
                      }),
                      variant: .outline,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'search.directory_subtitle'.i18n,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                        style: context.theme.typography.body.md.copyWith(
                          color: context.theme.colors.mutedForeground,
                        ),
                      ),
                    ),
                    if (query.isEmpty) ...[
                      const SizedBox(width: 12),
                      SearchDirViewToggle(
                        value: viewMode.value,
                        onChanged: (v) => viewMode.value = v,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            // ONE control row: search field + scope.
            Row(
              children: [
                Expanded(
                  child: searchField(
                    controller: controller,
                    hint: 'search.global_hint'.i18n,
                    onChange: (value) {
                      if (value.isEmpty) {
                        ref.read(searchPageProvider.notifier).setQuery('');
                      }
                    },
                    onSubmit: (value) {
                      final trimmed = value.trim();
                      if (trimmed.isEmpty) return;
                      ref.read(searchPageProvider.notifier)
                        ..setQuery(trimmed)
                        ..addHistory(trimmed);
                    },
                  ),
                ),
                const SizedBox(width: 6),
                const SearchScopeControl(),
              ],
            ),
            const SizedBox(height: 8),
            if (query.isEmpty && history.isNotEmpty)
              _historyRow(context, ref, history),
            if (query.isEmpty) ...[
              const SizedBox(height: 8),
              Expanded(
                child: ScrollOffsetReporter(
                  // Distinct keys: the two branches are the same widget type
                  // at the same slot, so without them Flutter updates the
                  // directory's element into the results one and the old
                  // scroll offset opens the results with the title folded.
                  key: const ValueKey('directory-offset'),
                  offset: titleFold,
                  child: SearchSourcesDirectory(viewMode: viewMode.value),
                ),
              ),
            ] else ...[
              const SizedBox(height: 10),
              // One control row: the pinned rail (inline, no separate tier) +
              // scope/lang/sort + layout toggle.
              SearchResultsRail(
                leading: PinnedExtensionsStrip(
                  showLabel: false,
                  activePackageName: activeSource,
                  onSelect: (meta) {
                    final notifier = ref.read(searchPageProvider.notifier);
                    if (scopeMode == SearchScopeMode.specific &&
                        activeSource == meta.packageName) {
                      notifier.setScopeMode(SearchScopeMode.pinned);
                      return;
                    }
                    notifier.setSpecificPackages({meta.packageName});
                  },
                ),
              ),
              const FDivider(),
              const SizedBox(height: 12),
              Expanded(
                child: ScrollOffsetReporter(
                  key: const ValueKey('results-offset'),
                  offset: titleFold,
                  child: SearchResultsBody(query: query),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// "Recent:" + removable query chips, shown on the empty-query landing.
  Widget _historyRow(
    BuildContext context,
    WidgetRef ref,
    List<String> history,
  ) {
    final colors = context.theme.colors;
    return Row(
      children: [
        Icon(FLucideIcons.history, size: 13, color: colors.mutedForeground),
        const SizedBox(width: 6),
        Text(
          'search.recent_label'.i18n,
          style: context.theme.typography.body.sm.copyWith(
            color: colors.mutedForeground,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final q in history.take(5))
                SearchHistoryChip(
                  query: q,
                  onPick: () =>
                      ref.read(searchPageProvider.notifier).setQuery(q),
                  onRemove: () =>
                      ref.read(searchPageProvider.notifier).removeHistory(q),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
