import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/ui/features/search/view_models/search_view_model.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/loading_state.dart';
import 'package:miru_alpha/ui/core/error_state.dart';
import 'package:miru_alpha/ui/features/search/search_page.dart';

/// `/search` route entry. The mobile/desktop split lives in [SearchPage]
/// (platform-based, so the debug phone frame does not force the mobile layout
/// on desktop); this widget only gates on the view-model load.
class SearchView extends HookConsumerWidget {
  const SearchView({super.key, this.query});

  final String? query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModelAsync = ref.watch(searchViewModelProvider);

    return viewModelAsync.when(
      loading: () => const LoadingState(),
      error: (error, stack) => ErrorState(
        message: 'search.load_failed'.i18n,
        child: Text(error.toString(), textAlign: TextAlign.center),
      ),
      data: (state) => SearchPage(search: query),
    );
  }
}
