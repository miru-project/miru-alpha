import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_button.dart';

/// Side padding of a row in the detail page's unboxed list. The list reaches
/// this far into the gutter, so text and dividers still stand on it while a
/// press or a lift has room around the text.
const kFlatRowInset = 8.0;

/// A row of that list, with the divider on the gutter.
class FlatEpisodeRow extends StatelessWidget {
  const FlatEpisodeRow({super.key, required this.last, required this.child});

  final bool last;
  final Widget child;

  /// Every row is as tall: two lines of text or the 44 button, and 16 around.
  static double extentOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(44) + 16;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      // A group of one: the tile needs a group to be styled as one of a list.
      FTileGroup.builder(
        count: 1,
        divider: .none,
        physics: const NeverScrollableScrollPhysics(),
        style: flatEpisodeGroupStyle,
        tileBuilder: (_, _) => child,
      ),
      if (!last)
        Positioned(
          left: kFlatRowInset,
          right: kFlatRowInset,
          bottom: 0,
          height: 1,
          child: ColoredBox(color: context.theme.colors.border),
        ),
    ],
  );
}
