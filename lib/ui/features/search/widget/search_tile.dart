import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';

/// One hit on a source's own page: cover, the title over its foot, and the
/// source's update text ([update], already readable) when it sent one.
class SearchTile extends StatelessWidget {
  const SearchTile({
    super.key,
    required this.title,
    required this.cover,
    required this.update,
    required this.onTap,
  });

  final String title;
  final String cover;
  final String update;
  final VoidCallback onTap;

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
      semanticsLabel: [title, if (update.isNotEmpty) update].join(', '),
      excludeSemantics: true,
      onPress: onTap,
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
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(color: t.colors.border),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
