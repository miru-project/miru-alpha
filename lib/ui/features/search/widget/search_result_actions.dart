import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/home/detail_favorite_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tags_sheet.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Long-press menu of one source's result (mobile). Opening it is the tap.
List<ContextMenuAction> searchResultActions(
  BuildContext context,
  WidgetRef ref, {
  required ExtensionMeta meta,
  required ExtensionListItem item,
}) {
  final saved = ref
      .read(
        detailFavoriteProvider((
          package: meta.packageName,
          detailUrl: item.url,
        )),
      )
      .favorite;
  final row =
      saved ??
      Favorite(
        package: meta.packageName,
        url: item.url,
        type: meta.type.name,
        title: item.title,
        cover: item.cover,
        date: DateTime.now(),
      );
  return [
    if (saved == null)
      ContextMenuAction(
        label: 'media.add_to_favorites'.i18n,
        icon: FLucideIcons.heart,
        onPress: () async {
          final stored = await ref
              .read(favoritePageProvider.notifier)
              .saveFavorite(row);
          if (stored == null) {
            showSimpleToast('favorite.add_failed'.i18n);
          } else {
            iconsMessageToast(
              title: 'favorite.added'.i18n,
              icon: FLucideIcons.heart,
              duration: 2,
            );
          }
        },
      ),
    // unsaved title: the first tag also saves it
    ContextMenuAction(
      label: 'favorite.tags'.i18n,
      detail: saved == null ? null : favoriteTagsLabel(ref, saved),
      icon: FLucideIcons.tag,
      onPress: () => showFavoriteTagsSheet(context, [row]),
    ),
    ContextMenuAction(
      label: 'search.search_all_hint'.i18n,
      icon: FLucideIcons.search,
      onPress: () => context.push('/search/input', extra: item.title),
    ),
    if (saved != null)
      ContextMenuAction(
        label: 'common.remove_favorite'.i18n,
        icon: FLucideIcons.heartMinus,
        destructive: true,
        onPress: () => removeFavoriteWithUndo(ref, saved),
      ),
  ];
}
