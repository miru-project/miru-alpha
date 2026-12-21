import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The live result count, shown inline beside the results title.
///
/// Replaces the old "N items · M sources" sub-header row (a 5th chrome row).
/// Counts and source total read from the same providers the result list does,
/// so the numbers cannot disagree with what is on screen.
class SearchResultCountBadge extends ConsumerWidget {
  const SearchResultCountBadge({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageProvider);
    final packages = state.searchScopePackages.toList();
    var total = 0;
    var done = 0;
    for (final pkg in packages) {
      final snap = ref.watch(
        fetchExtensionSearchLatestProvider.call(pkg, 1, query: state.query),
      );
      if (!snap.isLoading) done++;
      total += snap.value?.length ?? 0;
    }
    final searching = done < packages.length;
    final muted = context.theme.typography.body.sm.copyWith(
      color: context.theme.colors.mutedForeground,
    );
    return Row(
      spacing: 8,
      children: [
        if (!searching || total > 0)
          SmallBadge(
            label: (total == 1 ? 'search.result_one' : 'search.results_count')
                .i18n
                .fill({'count': '$total'}),
            variant: .secondary,
          ),
        if (searching) ...[
          const SizedBox.square(dimension: 12, child: FCircularProgress()),
          Text(
            (packages.length == 1
                    ? 'search.progress_sources_one'
                    : 'search.progress_sources')
                .i18n
                .fill({'done': '$done', 'total': '${packages.length}'}),
            style: muted,
          ),
        ] else
          Text(
            (packages.length == 1
                    ? 'search.results_meta_source'
                    : 'search.results_meta_sources')
                .i18n
                .fill({'count': '${packages.length}'}),
            style: muted,
          ),
      ],
    );
  }
}
