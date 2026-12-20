import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/grid_view/index.dart';
import 'package:miru_alpha/ui/features/search/widget/search_grid_view.dart';
import 'package:miru_alpha/utils/core/device_util.dart';

/// First-page loading state of `/search/single`.
///
/// Mobile mirrors [SearchGridView]'s mobile grid exactly (same delegate, no
/// padding, cell-filling skeleton), so loading -> results swaps tile for tile
/// with no size jump. Desktop keeps its own grid.
class SearchGridLoadingWidget extends StatelessWidget {
  final ScrollController scrollController;
  const SearchGridLoadingWidget({super.key, required this.scrollController});

  @override
  Widget build(BuildContext context) {
    if (DeviceUtil.isMobileLayout(context)) {
      return GridView.builder(
        padding: EdgeInsets.zero,
        controller: scrollController,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: kSearchMobileGridDelegate,
        itemCount: 8,
        itemBuilder: (context, index) => const MobileTileLoadingBox(),
      );
    }
    return LayoutBuilder(
      builder: (context, cons) => MiruGridView(
        scrollController: scrollController,
        mobileGridDelegate: kSearchMobileGridDelegate,
        desktopGridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cons.maxWidth ~/ 180,
          childAspectRatio: 0.6,
        ),
        itemBuilder: (context, index) => const MiruGridTileLoadingBox(),
        itemCount: 20,
      ),
    );
  }
}
