import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/ui/core/grid_view/index.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';
import 'package:miru_alpha/ui/features/search/widget/search_grid_view.dart';
import 'package:miru_alpha/utils/core/device_util.dart';

/// First-page loading state of `/search/single`.
///
/// Mobile mirrors [SearchGridView]'s mobile grid exactly (same delegate, no
/// padding, cell-filling skeleton), so loading -> results swaps tile for tile
/// with no size jump. Desktop: same header + [DesktopSearchGrid] geometry.
class SearchGridLoadingWidget extends StatelessWidget {
  final ScrollController scrollController;

  /// Desktop header source (same header as the loaded grid).
  final ExtensionMeta? meta;
  const SearchGridLoadingWidget({
    super.key,
    required this.scrollController,
    this.meta,
  });

  @override
  Widget build(BuildContext context) {
    if (DeviceUtil.isMobileLayout(context)) {
      return LayoutBuilder(
        builder: (context, cons) => GridView.builder(
          padding: EdgeInsets.zero,
          controller: scrollController,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: searchMobileGrid(cons.maxWidth),
          itemCount: 4 * searchMobileColumns(cons.maxWidth),
          itemBuilder: (context, index) => const MobileTileLoadingBox(),
        ),
      );
    }
    final meta = this.meta;
    return LayoutBuilder(
      builder: (context, cons) {
        final grid = DesktopSearchGrid.of(cons.maxWidth);
        return SearchSkeletonPulse(
          child: CustomScrollView(
            controller: scrollController,
            physics: const NeverScrollableScrollPhysics(),
            slivers: [
              if (meta != null)
                SliverToBoxAdapter(child: DesktopSingleHeader(meta: meta)),
              SliverPadding(
                padding: grid.padding,
                sliver: SliverGrid.builder(
                  gridDelegate: grid.delegate,
                  itemCount: grid.columns * 3,
                  itemBuilder: (_, _) =>
                      const DesktopResultCardSkeleton(withMeta: true),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
