import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter_pill.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Ways through a list of some length: to where the user is, Unread,
/// Downloaded, a hundred at a time. Stays on screen while the list scrolls;
/// then Play, which has scrolled away, joins it.
class EpisodeFilterBar extends StatelessWidget {
  const EpisodeFilterBar({
    super.key,
    required this.count,
    required this.video,
    required this.filter,
    required this.onFilter,
    required this.current,
    required this.onCurrent,
    required this.onPlay,
    required this.pinned,
    required this.inset,
  });

  final int count;
  final bool video;
  final EpisodeFilter filter;
  final ValueChanged<EpisodeFilter> onFilter;

  /// Number of the episode to continue with; null when nothing was opened.
  final String? current;

  /// Scrolls to [current].
  final VoidCallback onCurrent;
  final VoidCallback onPlay;

  /// The list has scrolled under it.
  final bool pinned;
  final double inset;

  static const extent = 52.0;

  /// A list this short is seen at a glance.
  static bool worthIt(int count) => count > 6;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final current = this.current;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.background,
        border: pinned
            ? Border(bottom: BorderSide(color: colors.border))
            : null,
      ),
      // Fixed height: it is pinned.
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: inset),
                child: Row(
                  spacing: 6,
                  children: [
                    if (current != null)
                      EpisodeFilterPill(
                        icon: FLucideIcons.locateFixed,
                        semanticsLabel: 'detail.jump_to'.fill({'n': current}),
                        onPress: onCurrent,
                      ),
                    _pill(
                      video
                          ? 'detail.batch_unwatched'.i18n
                          : 'detail.batch_unread'.i18n,
                      const .kind(.unseen),
                    ),
                    _pill('media.downloaded'.i18n, const .kind(.downloaded)),
                    for (var i = 0; i < EpisodeFilter.ranges(count); i++)
                      _pill(
                        '${i * EpisodeFilter.size + 1}–'
                        '${((i + 1) * EpisodeFilter.size).clamp(0, count)}',
                        .range(i),
                      ),
                  ],
                ),
              ),
            ),
            if (pinned && current != null)
              Padding(
                padding: const EdgeInsets.only(left: 8, right: kPageGutter),
                child: FButton(
                  size: .sm,
                  mainAxisSize: .min,
                  prefix: const Icon(FLucideIcons.play),
                  onPress: onPlay,
                  child: Text(
                    (video ? 'home.episode_chip' : 'home.chapter_chip').fill({
                      'n': current,
                    }),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label, EpisodeFilter value) {
    final on = filter == value;
    return EpisodeFilterPill(
      label: label,
      selected: on,
      onPress: () => onFilter(on ? EpisodeFilter.none : value),
    );
  }
}

/// Pins [EpisodeFilterBar] under the page header.
class EpisodeFilterBarDelegate extends SliverPersistentHeaderDelegate {
  const EpisodeFilterBarDelegate(this.bar);

  final EpisodeFilterBar Function(bool pinned) bar;

  @override
  double get maxExtent => EpisodeFilterBar.extent;

  @override
  double get minExtent => EpisodeFilterBar.extent;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlaps) =>
      SizedBox.expand(child: bar(shrinkOffset > 0 || overlaps));

  @override
  bool shouldRebuild(EpisodeFilterBarDelegate old) => true;
}
