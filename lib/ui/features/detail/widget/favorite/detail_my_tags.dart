import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/favorite_title.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The user's tags on the title as one quiet line; tap to edit. Always there
/// ("Add tag"), so nothing moves when the heart is pressed.
class DetailMyTags extends ConsumerWidget {
  const DetailMyTags({super.key, required this.title});

  final FavoriteTitle title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tags = title.watch(ref).tags;
    final colors = context.theme.colors;
    return FTappable(
      onPress: () => title.editTags(context, ref),
      semanticsLabel: tags.isEmpty ? null : 'favorite.edit_tags'.i18n,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            Icon(FLucideIcons.tag, size: 14, color: colors.mutedForeground),
            Flexible(
              child: Text(
                tags.isEmpty
                    ? 'favorite.add_tag'.i18n
                    : [for (final t in tags) t.name].join(', '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.theme.typography.body.sm.copyWith(
                  color: colors.foreground,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(
              tags.isEmpty ? FLucideIcons.plus : FLucideIcons.pencil,
              size: 12,
              color: colors.mutedForeground,
            ),
          ],
        ),
      ),
    );
  }
}
