import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Pinned vs All execution scope, sized to sit beside the search field in the
/// one-row header (the old 3-tab segmented control was a second tier).
class SearchScopeControl extends ConsumerWidget {
  const SearchScopeControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageProvider);
    final notifier = ref.read(searchPageProvider.notifier);
    // All = every visible source (matches the title badge), not the current
    // scope-package count — otherwise the two read "All (21)" vs "All (0)".
    final count = state.visibleMetaData.length;
    return MiruSegmentedControl<SearchScopeMode>(
      segments: [
        MiruSegment(
          value: .pinned,
          label: 'search.scope_search_pinned'.i18n.fill({
            'count': '${state.existedPinnedExtensions.length}',
          }),
        ),
        MiruSegment(
          value: .all,
          label: 'search.scope_search_all'.i18n.fill({'count': '$count'}),
        ),
      ],
      // NOTE: `specific` has no segment of its own, so this renders with no
      // segment highlighted while a single source is scoped. Preserved as-is
      // from the original; changing it is a behaviour fix, not a refactor.
      selected: state.scopeMode == SearchScopeMode.specific
          ? SearchScopeMode.specific
          : state.scopeMode,
      onSelected: notifier.setScopeMode,
      dense: true,
      selectedVariant: .secondary,
    );
  }
}
