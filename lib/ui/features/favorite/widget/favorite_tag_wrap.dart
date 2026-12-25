import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/features/favorite/widget/favorite_tag_chip.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The user's tags as chips, in their own order.
class FavoriteTagWrap extends StatelessWidget {
  const FavoriteTagWrap({super.key, required this.groups, required this.chip});

  final List<FavoriteGroup> groups;
  final Widget Function(FavoriteGroup group) chip;

  @override
  Widget build(BuildContext context) {
    if (groups.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'favorite.tags_none_mobile'.i18n,
          textAlign: TextAlign.center,
          style: context.theme.typography.body.sm.copyWith(
            color: context.theme.colors.mutedForeground,
          ),
        ),
      );
    }
    return Wrap(
      spacing: kFavoriteChipGap,
      runSpacing: kFavoriteChipGap,
      children: [
        for (final g in groups)
          KeyedSubtree(key: ValueKey(favoriteGroupKey(g.name)), child: chip(g)),
      ],
    );
  }
}
