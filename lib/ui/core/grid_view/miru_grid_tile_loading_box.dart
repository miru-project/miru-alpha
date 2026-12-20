import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:shimmer/shimmer.dart';

class MiruGridTileLoadingBox extends StatelessWidget {
  const MiruGridTileLoadingBox({super.key, this.width, this.height});
  final double? width;
  final double? height;
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Shimmer.fromColors(
            baseColor: context.theme.colors.background,
            highlightColor: context.theme.colors.secondary,
            child: SizedBox(
              width: width ?? 200,
              height: height,
              child: Container(
                width: width ?? 200,
                height: height,
                decoration: BoxDecoration(
                  color: context.theme.colors.mutedForeground,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Shimmer.fromColors(
          baseColor: context.theme.colors.background,
          highlightColor: context.theme.colors.secondary,
          child: SizedBox(
            height: 60,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 5,
              ),
              child: Container(
                height: 10,
                decoration: BoxDecoration(
                  color: context.theme.colors.mutedForeground,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Skeleton of [MiruMobileTile]: fills its grid cell (no inset, no fixed
/// width) with the tile's own card radius, so it is the tile's exact size.
class MobileTileLoadingBox extends StatelessWidget {
  const MobileTileLoadingBox({super.key, this.width, this.height});
  final double? width;
  final double? height;
  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Shimmer.fromColors(
      baseColor: colors.muted,
      highlightColor: colors.background,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: colors.muted,
          borderRadius: context.theme.cardStyle.decoration.borderRadius,
        ),
      ),
    );
  }
}
