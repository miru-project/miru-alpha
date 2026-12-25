import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter_pill.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Ways through a long chapter list: back to the open chapter, Unread, a
/// hundred at a time (lit: the one on screen).
class ChapterDrawerBar extends StatelessWidget {
  const ChapterDrawerBar({
    super.key,
    required this.count,
    required this.openNumber,
    required this.onLocate,
    required this.unread,
    required this.onUnread,
    required this.range,
    required this.onRange,
    required this.reversed,
  });

  final int count;
  final String openNumber;
  final VoidCallback onLocate;
  final bool unread;
  final VoidCallback onUnread;

  /// Null while the list is narrowed: a filtered list has no ranges.
  final int? range;
  final ValueChanged<int> onRange;
  final bool reversed;

  @override
  Widget build(BuildContext context) {
    final ranges = [for (var i = 0; i < EpisodeRange.count(count); i++) i];
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Row(
        children: [
          // these two stay; only the ranges scroll
          const SizedBox(width: kPageGutter),
          EpisodeFilterPill(
            icon: FLucideIcons.locateFixed,
            semanticsLabel: 'detail.jump_to'.fill({'n': openNumber}),
            onPress: onLocate,
          ),
          const SizedBox(width: 8),
          EpisodeFilterPill(
            label: 'detail.batch_unread'.i18n,
            selected: unread,
            onPress: onUnread,
          ),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(left: 8, right: kPageGutter),
              child: Row(
                spacing: 8,
                children: [
                  for (final i in reversed ? ranges.reversed : ranges)
                    _LitPill(
                      key: ValueKey(i),
                      label:
                          '${i * EpisodeRange.size + 1}–'
                          '${((i + 1) * EpisodeRange.size).clamp(0, count)}',
                      lit: i == range,
                      onPress: () => onRange(i),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Slides itself into sight when it lights up.
class _LitPill extends StatefulWidget {
  const _LitPill({
    super.key,
    required this.label,
    required this.lit,
    required this.onPress,
  });

  final String label;
  final bool lit;
  final VoidCallback onPress;

  @override
  State<_LitPill> createState() => _LitPillState();
}

class _LitPillState extends State<_LitPill> {
  @override
  void initState() {
    super.initState();
    if (widget.lit) _reveal();
  }

  @override
  void didUpdateWidget(_LitPill old) {
    super.didUpdateWidget(old);
    if (widget.lit && !old.lit) _reveal();
  }

  void _reveal() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box == null) return;
    // the pills' own scroller only: ensureVisible would move the sheet too
    Scrollable.of(context).position.ensureVisible(
      box,
      alignment: 0.5,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    );
  });

  @override
  Widget build(BuildContext context) => EpisodeFilterPill(
    label: widget.label,
    selected: widget.lit,
    onPress: widget.onPress,
  );
}
