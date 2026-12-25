import 'package:flutter/rendering.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter_pill.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Ways through a list of some length: to where the user is, Unread,
/// Downloaded, a hundred at a time (lit: the one on screen). Stays on screen while the list scrolls;
/// then Play, which has scrolled away, joins it.
class EpisodeFilterBar extends HookWidget {
  const EpisodeFilterBar({
    super.key,
    required this.count,
    required this.video,
    required this.kind,
    required this.onKind,
    required this.range,
    required this.onRange,
    required this.reversed,
    required this.current,
    required this.onCurrent,
    required this.onPlay,
    required this.pinned,
    required this.inset,
  });

  final int count;
  final bool video;
  final EpisodeKind? kind;
  final ValueChanged<EpisodeKind?> onKind;

  /// The range scrolled to; null while [kind] narrows the list.
  final int? range;

  /// Jumps to a range.
  final ValueChanged<int> onRange;

  /// Last episode first; the ranges follow.
  final bool reversed;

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
    final scroll = useScrollController();
    final lit = useMemoized(GlobalKey.new);
    final before = usePrevious(range);
    // Slides the lit range into sight as the list moves on.
    useEffect(() {
      if (range == null || before == null || before == range) return null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final box = lit.currentContext?.findRenderObject();
        if (box == null || !scroll.hasClients) return;
        final view = RenderAbstractViewport.of(box);
        const margin = 12.0;
        final last = view.getOffsetToReveal(box, 0).offset - margin;
        final first = view.getOffsetToReveal(box, 1).offset + margin;
        final at = scroll.offset;
        final to = (at < first ? first : (at > last ? last : at)).clamp(
          0.0,
          scroll.position.maxScrollExtent,
        );
        if (to == at) return;
        MediaQuery.disableAnimationsOf(context)
            ? scroll.jumpTo(to)
            : scroll.animateTo(
                to,
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
              );
      });
      return null;
    }, [range]);
    final ranges = [for (var i = 0; i < EpisodeRange.count(count); i++) i];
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
                controller: scroll,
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
                      .unseen,
                    ),
                    _pill('media.downloaded'.i18n, .downloaded),
                    for (final i in reversed ? ranges.reversed : ranges)
                      EpisodeFilterPill(
                        key: i == range ? lit : null,
                        label:
                            '${i * EpisodeRange.size + 1}–'
                            '${((i + 1) * EpisodeRange.size).clamp(0, count)}',
                        selected: i == range,
                        onPress: () => onRange(i),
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

  Widget _pill(String label, EpisodeKind value) {
    final on = kind == value;
    return EpisodeFilterPill(
      label: label,
      selected: on,
      onPress: () => onKind(on ? null : value),
    );
  }
}

/// Pins [EpisodeFilterBar] under the page header.
class EpisodeFilterBarDelegate extends SliverPersistentHeaderDelegate {
  const EpisodeFilterBarDelegate(this.bar);

  final Widget Function(bool pinned) bar;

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
