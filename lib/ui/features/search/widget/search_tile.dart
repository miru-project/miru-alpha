import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';

/// One hit on a source's own page: cover, the title over its foot, and the
/// source's update text ([update], already readable) when it sent one.
class SearchTile extends StatelessWidget {
  const SearchTile({
    super.key,
    required this.title,
    required this.cover,
    required this.update,
    required this.onTap,
    this.onLongPress,
    this.favorite = false,
  });

  final String title;
  final String cover;
  final String update;
  final VoidCallback onTap;

  /// Opens the enclosing [ContextMenuRegion]'s menu.
  final VoidCallback? onLongPress;

  /// Already in the user's favorites.
  final bool favorite;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final radius = t.style.borderRadius.md;
    final placeholder = ColoredBox(
      color: t.colors.muted,
      child: Center(
        child: Icon(
          FLucideIcons.image,
          size: 24,
          color: t.colors.mutedForeground,
        ),
      ),
    );
    return FTappable(
      semanticsLabel: [
        title,
        if (update.isNotEmpty) update,
        if (favorite) 'media.favorited'.i18n,
      ].join(', '),
      excludeSemantics: true,
      onPress: onTap,
      onLongPress: onLongPress,
      child: ContextMenuTarget(
        borderRadius: radius,
        child: ClipRRect(
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (cover.isEmpty)
                placeholder
              else
                ImageWidget(
                  imageUrl: cover,
                  fit: BoxFit.cover,
                  borderRadius: 0,
                  loadingChild: placeholder,
                  errChild: placeholder,
                ),
              // Favorites' scrim: white text on any art.
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.5, 0.7, 1],
                    colors: [
                      Color(0x00000000),
                      Color(0x80000000),
                      Color(0xF0000000),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: t.typography.body.xs.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    if (update.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        update,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.typography.body.xs2.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (favorite)
                const Positioned(top: 6, right: 6, child: FavoriteMark()),
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: radius,
                  border: Border.all(color: t.colors.border),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "You have this one", on a result's cover.
class FavoriteMark extends StatelessWidget {
  const FavoriteMark({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'media.favorited'.i18n,
    child: Container(
      // The type badge's surface and height, across from it.
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(160),
        borderRadius: BorderRadius.circular(5),
      ),
      child: const Icon(Icons.favorite, size: 12, color: Colors.white),
    ),
  );
}
