import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/home/detail_favorite_provider.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/favorite/widget/desktop_favorite_view.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tags_sheet.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The title a page is about, as the favorites store needs it.
@immutable
class FavoriteTitle {
  const FavoriteTitle({
    required this.detail,
    required this.meta,
    required this.detailUrl,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;

  DetailFavorite watch(WidgetRef ref) => ref.watch(
    detailFavoriteProvider((package: meta.packageName, detailUrl: detailUrl)),
  );

  DetailFavorite _read(WidgetRef ref) => ref.read(
    detailFavoriteProvider((package: meta.packageName, detailUrl: detailUrl)),
  );

  /// The stored row, else one ready to be saved.
  Favorite _row(WidgetRef ref) =>
      _read(ref).favorite ??
      Favorite(
        package: meta.packageName,
        url: detailUrl,
        type: meta.type.name,
        title: detail.title,
        cover: detail.cover,
        date: DateTime.now(),
      );

  /// One tap either way; removing can be undone, tags included.
  Future<void> toggle(BuildContext context, WidgetRef ref) async {
    context.theme.hapticFeedback.selectionClick();
    if (_read(ref).favorite case final favorite?) {
      removeFavoriteWithUndo(ref, favorite);
      return;
    }
    final saved = await ref
        .read(favoritePageProvider.notifier)
        .saveFavorite(_row(ref));
    if (saved == null) showSimpleToast('favorite.add_failed'.i18n);
  }

  /// The tag editor of the Favorites page. Saving tags favorites the title.
  Future<void> editTags(BuildContext context, WidgetRef ref) {
    context.theme.hapticFeedback.selectionClick();
    final row = _row(ref);
    return DeviceUtil.isMobileLayout(context)
        ? showFavoriteTagsSheet(context, [row])
        : showFavoriteTagsDialog(context, row);
  }

  /// Whether the user's own tag [name] is on this title.
  static bool holds(DetailFavorite favorite, String name) => favorite.tags.any(
    (g) => favoriteGroupKey(g.name) == favoriteGroupKey(name),
  );

  /// Puts the user's tag [name] on this title, creating it if needed, or
  /// takes it off.
  Future<void> setTag(WidgetRef ref, String name, {required bool on}) async {
    final store = ref.read(favoritePageProvider.notifier);
    final row = _row(ref);
    final key = favoriteGroupKey(name);
    try {
      if (on && await store.createFavoriteGroup(name) == .failed) {
        throw StateError('tag not created: $name');
      }
      await store.editFavoriteTags(
        [row],
        add: {if (on) key},
        remove: {if (!on) key},
      );
      showSimpleToast(
        (on ? 'detail.genre_tagged' : 'detail.genre_untagged').fill({
          'tag': name,
        }),
        2,
      );
    } catch (_) {
      showSimpleToast('favorite.tags_failed'.i18n);
    }
  }
}
