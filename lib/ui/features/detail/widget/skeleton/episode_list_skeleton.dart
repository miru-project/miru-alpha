import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_rail.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/flat_episode_row.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton.dart';

/// `MobileDetailSilverlist` before its data: the rail's height, then rows of
/// the loaded height.
class EpisodeListSkeleton extends StatelessWidget {
  const EpisodeListSkeleton({super.key});

  static const _rows = 8;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: EpisodeRail.extent),
      for (var i = 0; i < _rows; i++)
        SizedBox(
          height: FlatEpisodeRow.extentOf(context),
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: context.theme.colors.border),
              ),
            ),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: DetailSkeleton(width: i.isEven ? 180 : 140, height: 14),
            ),
          ),
        ),
    ],
  );
}
