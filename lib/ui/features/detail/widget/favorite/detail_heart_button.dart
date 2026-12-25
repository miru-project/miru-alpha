import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/animted_icon/heart.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/favorite_title.dart';

/// Header heart (mobile).
class DetailHeartButton extends ConsumerWidget {
  const DetailHeartButton({super.key, required this.title});

  final FavoriteTitle title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final saved = title.watch(ref).favorite != null;
    return FButton.icon(
      variant: .ghost,
      semanticsLabel: saved
          ? 'common.remove_favorite'.i18n
          : 'media.add_to_favorites'.i18n,
      onPress: () => title.toggle(context, ref),
      child: HeartButton(
        size: 20,
        // Filled says it; the accent is kept for Play.
        activeColor: colors.foreground,
        inactiveColor: colors.foreground,
        isLiked: saved,
      ),
    );
  }
}
