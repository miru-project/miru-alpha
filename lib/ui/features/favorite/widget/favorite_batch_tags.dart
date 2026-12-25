import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_new_tag_field.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tag_chip.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tag_wrap.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Tags of several titles at once. A tag held by only some of them stays that
/// way until it is tapped: saving writes the changed tags alone.
class FavoriteBatchTags extends HookConsumerWidget {
  const FavoriteBatchTags({super.key, required this.favorites});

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

    int count(FavoriteGroup g) =>
        favorites.where(g.favorites.toSet().contains).length;
    TagHeld before(FavoriteGroup g) => switch (count(g)) {
      0 => .none,
      final n when n == favorites.length => .all,
      _ => .some,
    };
    TagHeld now(FavoriteGroup g) => switch (changes.value[_key(g)]) {
      null => before(g),
      true => .all,
      false => .none,
    };

    // some → all → none → some; all ⇄ none
    void tap(FavoriteGroup g) {
      context.theme.hapticFeedback.selectionClick();
      final next = switch ((now(g), before(g))) {
        (.none, .some) => TagHeld.some,
        (.none, _) || (.some, _) => TagHeld.all,
        (.all, _) => TagHeld.none,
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
          FavoriteTagWrap(
            groups: groups,
            chip: (g) => FavoriteTagChip(
              name: g.name,
              held: now(g),
              note: now(g) == .some
                  ? 'favorite.tag_some'.i18n.fill({
                      'n': '${count(g)}',
                      'total': '${favorites.length}',
                    })
                  : null,
              onPress: saving.value ? null : () => tap(g),
            ),
          ),
        ],
      ),
    );
  }

  static String _key(FavoriteGroup g) => favoriteGroupKey(g.name);
}
