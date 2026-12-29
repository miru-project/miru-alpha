import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_button.dart';

/// Name of the open chapter. A new one pushes the old one out, coming from the
/// side of the button that leads to it.
class ReaderChapterLabel extends HookWidget {
  const ReaderChapterLabel({
    super.key,
    required this.label,
    required this.group,
    required this.index,
    required this.reversed,
  });

  final String label;
  final int group;
  final int index;

  /// Next is on the left (right-to-left reading).
  final bool reversed;

  @override
  Widget build(BuildContext context) {
    // turn: a new key each time, so going back and forth never mixes names up
    final last = useRef((group: group, index: index, turn: 0, side: 1.0));
    final was = last.value;
    if (was.group != group || was.index != index) {
      final forward = was.group == group
          ? index > was.index
          : group > was.group;
      last.value = (
        group: group,
        index: index,
        turn: was.turn + 1,
        side: forward == reversed ? -1 : 1,
      );
    }
    final (:turn, :side, group: _, index: _) = last.value;
    final current = ValueKey(turn);

    return ClipRect(
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (child, leaving) => Stack(
          alignment: AlignmentDirectional.centerStart,
          children: [...leaving, ?child],
        ),
        transitionBuilder: (child, animation) => SlideTransition(
          position: Tween(
            begin: Offset(child.key == current ? side : -side, 0),
            end: Offset.zero,
          ).animate(animation),
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: Align(
          key: current,
          alignment: AlignmentDirectional.centerStart,
          heightFactor: 1,
          child: ReaderLabel(
            label,
            style: context.theme.typography.body.xs.copyWith(
              fontWeight: FontWeight.w600,
              color: context.theme.colors.foreground,
            ),
          ),
        ),
      ),
    );
  }
}
