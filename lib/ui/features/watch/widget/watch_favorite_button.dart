import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/favorite_title.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';

/// The watch page's bookmark toggle, mounted in the episodes header row.
/// Backed by the same favorites store the detail page's favorite dialog
/// manages, so both surfaces always agree.
class WatchFavoriteButton extends ConsumerWidget {
  const WatchFavoriteButton({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = FavoriteTitle(
      detail: detail,
      meta: meta,
      detailUrl: detailUrl,
    );
    final favorited = title.watch(ref).favorite != null;
    final colors = context.theme.colors;
    return FButton.icon(
      onPress: () => title.toggle(context, ref),
      child: Icon(
        favorited ? FLucideIcons.bookmarkCheck : FLucideIcons.bookmark,
        color: favorited ? colors.primaryInk : null,
        semanticLabel: favorited
            ? 'media.favorited'.i18n
            : 'media.add_to_favorites'.i18n,
      ),
    );
  }
}
