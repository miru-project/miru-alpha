import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/search_scope.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

class DesktopFavoriteSearchBar extends HookConsumerWidget {
  const DesktopFavoriteSearchBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(favoritePageProvider.select((e) => e.query));
    final controller = useTextEditingController(text: query);
    // Header search targets this field (find-in-page) and can clear the
    // query; keep the field in step with the provider.
    final focusNode = usePageSearchFocus(ref, SearchScopeKind.favorites);
    useEffect(() {
      if (controller.text != query) controller.text = query;
      return null;
    }, [query]);

    return SizedBox(
      height: 60,
      child: Row(
        children: [
          const SizedBox(width: 16),
          Expanded(
            child: FTextField(
              clearable: (value) => value.text.isNotEmpty,
              focusNode: focusNode,
              control: FTextFieldControl.managed(
                controller: controller,
                onChange: (value) => ref
                    .read(favoritePageProvider.notifier)
                    .filterWithKeyword(value.text),
              ),
              hint: 'common.search_for_favorites'.i18n,
              onSubmit: (value) {
                ref
                    .read(favoritePageProvider.notifier)
                    .filterWithKeyword(value);
              },
            ),
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }
}
