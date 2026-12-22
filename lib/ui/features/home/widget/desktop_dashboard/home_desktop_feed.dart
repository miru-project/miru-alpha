import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_filter.dart';
import 'package:miru_alpha/ui/features/favorite/widget/desktop_favorite_view.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_section_header.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_shelf.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Favorites shelf: the Favorites page's own tile without its type badge.
/// Tags stay in the sidebar and on that page.
class HomeDesktopFeed extends ConsumerWidget {
  const HomeDesktopFeed({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = watchHomeType(ref);
    final loading = ref.watch(favoritePageProvider.select((s) => s.loading));
    final items = watchHomeFavorites(ref);
    // a type without favorites has no shelf; "All" keeps the invite
    if (items.isEmpty && !loading && type != ExtensionType.all) {
      return const SizedBox.shrink();
    }

    return HomeDesktopShelf(
      title: 'favorite.name'.i18n,
      resetKey: type,
      placeholder: items.isNotEmpty
          ? null
          : loading
          ? const HomeShelfSkeleton()
          : HomeEmpty(
              icon: FLucideIcons.heart,
              text: 'home.library_empty_subtitle'.i18n,
              action: FButton(
                variant: .outline,
                mainAxisSize: .min,
                onPress: () => context.push('/extension'),
                child: Text('home.favorites_empty_cta'.i18n),
              ),
            ),
      action: items.isEmpty
          ? null
          : HomeSectionAction(
              label: 'home.view_all'.i18n,
              onPress: () => context.push('/home/favorite'),
            ),
      textHeight: FavoriteDesktopTile.textBlockHeight(context),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final f = items[i];
        return FavoriteDesktopTile(
          key: ValueKey((f.package, f.url)),
          favorite: f,
          showTypeBadge: false,
          onOpen: () => _open(context, ref, f),
          onRemove: () => confirmRemoveFavorite(context, ref, f),
        );
      },
    );
  }

  void _open(BuildContext context, WidgetRef ref, Favorite favorite) {
    final meta = findMeta(ref, favorite.package);
    if (meta != null) openDetail(context, meta, favorite.url);
  }
}
