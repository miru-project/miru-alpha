import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_batch_tags.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_title_tags.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// "Watching · Action", as menus show a title's tags.
String favoriteTagsLabel(WidgetRef ref, Favorite favorite) {
  final names = [
    for (final g in ref.read(favoritePageProvider).favoriteGroups)
      if (g.favorites.contains(favorite)) g.name,
  ];
  return names.isEmpty ? 'favorite.no_tags'.i18n : names.join(' · ');
}

/// Tags of one title, saved as they are tapped. With [confirm] (batch editing)
/// nothing is written until Save; resolves to true then.
Future<bool?> showFavoriteTagsSheet(
  BuildContext context,
  List<Favorite> favorites, {
  bool confirm = false,
}) => showFSheet<bool>(
  context: context,
  side: .btt,
  // Own height below; the default ratio would clip it over the keyboard.
  mainAxisMaxRatio: null,
  builder: (context) =>
      FavoriteTagsSheet(favorites: favorites, confirm: confirm),
);

class FavoriteTagsSheet extends StatelessWidget {
  const FavoriteTagsSheet({
    super.key,
    required this.favorites,
    this.confirm = false,
  });

  final List<Favorite> favorites;
  final bool confirm;

  @override
  Widget build(BuildContext context) => confirm || favorites.length > 1
      ? FavoriteBatchTags(favorites: favorites)
      : FavoriteTitleTags(favorite: favorites.single);
}
