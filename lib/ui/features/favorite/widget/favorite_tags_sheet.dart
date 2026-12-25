import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/ui/features/favorite/widget/desktop_favorite_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// "Watching · Action", as menus show a title's tags.
String favoriteTagsLabel(WidgetRef ref, Favorite favorite) {
  final names = [
    for (final g in ref.read(favoritePageProvider).favoriteGroups)
      if (g.favorites.contains(favorite)) g.name,
  ];
  return names.isEmpty ? 'favorite.no_tags'.i18n : names.join(' · ');
}

/// Tags of one title or a batch. Resolves to true once saved.
Future<bool?> showFavoriteTagsSheet(
  BuildContext context,
  List<Favorite> favorites,
) => showFSheet<bool>(
  context: context,
  side: .btt,
  // Own height below; the default ratio would clip it over the keyboard.
  mainAxisMaxRatio: null,
  builder: (context) => FavoriteTagsSheet(favorites: favorites),
);

/// How many of the edited titles hold a tag.
enum _Held { none, some, all }

/// A tag held by only some of the titles stays that way until it is tapped:
/// saving writes the changed tags alone.
class FavoriteTagsSheet extends HookConsumerWidget {
  const FavoriteTagsSheet({super.key, required this.favorites});

  final List<Favorite> favorites;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(
      favoritePageProvider.select((s) => s.favoriteGroups),
    );
    final notifier = ref.read(favoritePageProvider.notifier);
    // tag key → wanted state; absent = untouched
    final changes = useState(const <String, bool>{});
    final saving = useState(false);
    final colors = context.theme.colors;
    final typography = context.theme.typography;

    int count(FavoriteGroup g) =>
        favorites.where(g.favorites.toSet().contains).length;
    _Held before(FavoriteGroup g) => switch (count(g)) {
      0 => .none,
      final n when n == favorites.length => .all,
      _ => .some,
    };
    _Held now(FavoriteGroup g) => switch (changes.value[_key(g)]) {
      null => before(g),
      true => .all,
      false => .none,
    };

    // some → all → none → some; all ⇄ none
    void tap(FavoriteGroup g) {
      context.theme.hapticFeedback.selectionClick();
      final next = switch ((now(g), before(g))) {
        (.none, .some) => _Held.some,
        (.none, _) || (.some, _) => _Held.all,
        (.all, _) => _Held.none,
      };
      final edited = {...changes.value}..remove(_key(g));
      if (next != before(g)) edited[_key(g)] = next == .all;
      changes.value = edited;
    }

    Future<void> save() async {
      saving.value = true;
      try {
        await notifier.editFavoriteTags(
          favorites,
          add: {
            for (final e in changes.value.entries)
              if (e.value) e.key,
          },
          remove: {
            for (final e in changes.value.entries)
              if (!e.value) e.key,
          },
        );
        if (context.mounted) Navigator.of(context).pop(true);
        showSimpleToast('favorite.tags_saved'.i18n);
      } catch (_) {
        if (context.mounted) saving.value = false;
        showSimpleToast('favorite.tags_failed'.i18n);
      }
    }

    return HubSheetScaffold(
      title: favorites.length == 1
          ? 'favorite.tags_for'.i18n.fill({'title': favorites.first.title})
          : 'favorite.tags_for_count'.i18n.fill({
              'count': '${favorites.length}',
            }),
      subtitle: null,
      onClose: () => Navigator.of(context).pop(),
      footer: FButton(
        onPress: saving.value || changes.value.isEmpty ? null : save,
        child: Text('common.save'.i18n),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FavoriteNewTagField(
            autofocus: false,
            onDone: () {},
            // Made here, meant for these titles.
            onCreated: (name) => changes.value = {
              ...changes.value,
              favoriteGroupKey(name): true,
            },
          ),
          const SizedBox(height: 12),
          if (groups.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'favorite.tags_none_mobile'.i18n,
                textAlign: TextAlign.center,
                style: typography.body.sm.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            )
          else
            FTileGroup(
              divider: .full,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (final g in groups)
                  FTile(
                    key: ValueKey(_key(g)),
                    selected: now(g) == .all,
                    prefix: Icon(
                      switch (now(g)) {
                        .all => FLucideIcons.squareCheckBig,
                        .some => FLucideIcons.squareMinus,
                        .none => FLucideIcons.square,
                      },
                      size: 20,
                      color: now(g) == .none
                          ? colors.mutedForeground
                          : colors.primary,
                    ),
                    title: Text(
                      g.name,
                      style: now(g) == .none
                          ? null
                          : const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    details: now(g) == .some
                        ? Text(
                            'favorite.tag_some'.i18n.fill({
                              'n': '${count(g)}',
                              'total': '${favorites.length}',
                            }),
                          )
                        : null,
                    onPress: saving.value ? null : () => tap(g),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  static String _key(FavoriteGroup g) => favoriteGroupKey(g.name);
}
