import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The results rail: the pinned-source strip, then result language, sort order
/// and the layout presentation toggle.
///
/// One control tier: the pinned rail is the [leading] child, so scope, language,
/// sort and the view switch all share a single row instead of stacking.
class SearchResultsRail extends ConsumerWidget {
  const SearchResultsRail({super.key, this.leading});

  /// The pinned-source rail, merged into this row.
  final Widget? leading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageProvider);
    final notifier = ref.read(searchPageProvider.notifier);

    return Row(
      spacing: 6,
      children: [
        // Expanded, not Flexible: the pinned rail must claim every pixel the
        // trailing controls do not need. As a Flexible it shrink-wrapped to
        // ~300px inside a 1600px row and the strip's own width budget then
        // overflowed after one pill — the "+1 more" chip appeared next to
        // ~500px of empty space.
        if (leading != null) ...[
          Expanded(child: leading!),
          const SizedBox(width: 4),
        ],
        FDivider(
          axis: .vertical,
          style: FDividerStyleDelta.delta(
            padding: EdgeInsetsGeometryDelta.value(
              const EdgeInsets.symmetric(vertical: 6),
            ),
          ),
        ),
        // Desktop vocabulary: inline forui dropdowns, not the mobile
        // bottom-sheet picker chips.
        //
        // No Spacer before them: the pinned rail is the Expanded child, so it
        // already absorbs the leftover width. A Spacer would take flex 1
        // alongside it and the two would split the free space in half.
        SizedBox(
          width: 150,
          child: FSelect<String?>(
            control: .lifted(
              value: state.selectedLang,
              onChange: (v) => notifier.setSelectedLang(v),
            ),
            hint: '${'search.lang'.i18n}: ${'common.all'.i18n}',
            items: {
              '${'search.lang'.i18n}: ${'common.all'.i18n}': null,
              for (final lang
                  in state.visibleMetaData
                      .map((e) => e.lang.split(RegExp(r'[-_]')).first)
                      .toSet()
                      .toList()
                    ..sort())
                '${'search.lang'.i18n}: ${lang.toUpperCase()}': lang,
            },
          ),
        ),
        SizedBox(
          width: 170,
          child: FSelect<SearchSortMode>(
            control: .lifted(
              value: state.sort,
              onChange: (v) => notifier.setSort(v ?? state.sort),
            ),
            hint: 'search.sort_label'.i18n,
            items: {
              for (final mode in SearchSortMode.values)
                '${'search.sort_label'.i18n}: ${searchSortLabel(mode)}': mode,
            },
          ),
        ),
        // Layout switch as an icon-only toggle — one 28px square instead of a
        // second segmented control competing with the scope's. It closes the
        // row (view-mode controls sit at the trailing edge in every toolbar).
        FButton.icon(
          variant: .ghost,
          size: .xs,
          onPress: () => notifier.setResultsViewMode(
            state.resultsViewMode == ResultsViewMode.relevance
                ? ResultsViewMode.byExtension
                : ResultsViewMode.relevance,
          ),
          semanticsLabel: state.resultsViewMode == ResultsViewMode.relevance
              ? 'search.view_by_source'.i18n
              : 'search.view_relevance'.i18n,
          child: Icon(
            state.resultsViewMode == ResultsViewMode.relevance
                ? FLucideIcons.layoutGrid
                : FLucideIcons.list,
            size: 15,
            color: context.theme.colors.mutedForeground,
          ),
        ),
      ],
    );
  }
}
