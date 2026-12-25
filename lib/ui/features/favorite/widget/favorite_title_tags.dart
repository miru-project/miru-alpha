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
import 'package:miru_alpha/ui/features/favorite/widget/favorite_group_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Tags of one title. Every tap is saved at once, like the heart; there is no
/// Save. The first tag favorites a title that isn't one yet.
class FavoriteTitleTags extends HookConsumerWidget {
  const FavoriteTitleTags({super.key, required this.favorite});

  final Favorite favorite;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = ref.watch(
      favoritePageProvider.select((s) => s.favoriteGroups),
    );
    final saved = ref.watch(
      favoritePageProvider.select((s) => s.favorites.contains(favorite)),
    );
    final notifier = ref.read(favoritePageProvider.notifier);
    // tag key → tapped, not written yet
    final pending = useState(const <String, bool>{});

    bool holds(FavoriteGroup g) =>
        pending.value[favoriteGroupKey(g.name)] ??
        (saved && g.favorites.contains(favorite));

    Future<void> set(String name, bool on) async {
      final key = favoriteGroupKey(name);
      final mine = {...pending.value, key: on};
      pending.value = mine;
      var ok = true;
      try {
        await notifier.editFavoriteTags(
          [favorite],
          add: {if (on) key},
          remove: {if (!on) key},
        );
      } catch (_) {
        ok = false;
      }
      if (!ok) showSimpleToast('favorite.tags_failed'.i18n);
      // Tapped again meanwhile: that write is still to come.
      if (!context.mounted || pending.value[key] != on) return;
      pending.value = {...pending.value}..remove(key);
    }

    return HubSheetScaffold(
      title: 'favorite.tags_for'.i18n.fill({'title': favorite.title}),
      subtitle: saved
          ? 'favorite.tags_live'.i18n
          : 'favorite.tags_live_unsaved'.i18n,
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FavoriteNewTagField(
            autofocus: false,
            onDone: () {},
            // Made here, meant for this title.
            onCreated: (name) => set(name, true),
          ),
          const SizedBox(height: 16),
          FavoriteTagWrap(
            groups: groups,
            chip: (g) => FavoriteTagChip(
              name: g.name,
              held: holds(g) ? .all : .none,
              onPress: () {
                context.theme.hapticFeedback.selectionClick();
                set(g.name, !holds(g));
              },
            ),
          ),
          if (groups.isNotEmpty) ...[
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: FButton(
                variant: .ghost,
                size: .sm,
                mainAxisSize: .min,
                // Ghost has no edge: its icon starts where the chips do.
                style: const .delta(
                  contentStyle: .delta(
                    padding: .value(EdgeInsets.fromLTRB(0, 10, 12, 10)),
                  ),
                ),
                prefix: const Icon(FLucideIcons.settings2),
                onPress: () =>
                    showFavoriteGroupSheet(context, manageOnly: true),
                child: Text('favorite.manage_tags'.i18n),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
