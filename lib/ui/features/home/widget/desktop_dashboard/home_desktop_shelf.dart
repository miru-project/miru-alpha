import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_section_header.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_dashboard.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Poster size on every home shelf.
const kShelfPosterWidth = 148.0;
const _gap = 16.0;

/// One titled row of posters, paged by the header arrows (or shift + wheel).
/// The arrows show only when the row is longer than the window.
class HomeDesktopShelf extends HookWidget {
  const HomeDesktopShelf({
    super.key,
    required this.title,
    required this.itemCount,
    required this.itemBuilder,
    required this.textHeight,
    this.action,
    this.placeholder,
    this.resetKey,
  });

  final String title;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;

  /// Height under the 2:3 cover.
  final double textHeight;

  final Widget? action;

  /// Replaces the row (loading, empty, error).
  final Widget? placeholder;

  /// A new value returns the row to its start.
  final Object? resetKey;

  @override
  Widget build(BuildContext context) {
    final controller = useScrollController();
    final (atStart, atEnd) = _useEdges(controller, (itemCount, resetKey));
    useEffect(() {
      if (controller.hasClients) controller.jumpTo(0);
      return null;
    }, [resetKey]);

    void page(int direction) {
      final p = controller.position;
      const step = kShelfPosterWidth + _gap;
      // whole posters only; the cut one becomes the first of the next page
      final by = math.max(1, (p.viewportDimension / step).floor()) * step;
      final to = (p.pixels + direction * by).clamp(0.0, p.maxScrollExtent);
      if (MediaQuery.disableAnimationsOf(context)) {
        controller.jumpTo(to);
      } else {
        controller.animateTo(
          to,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: kDesktopSectionGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: math.max(
              kHomeSectionHeaderHeight,
              MediaQuery.textScalerOf(context).scale(kHomeSectionHeaderHeight),
            ),
            child: Row(
              children: [
                Text(
                  title,
                  style: context.theme.typography.body.lg.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
                const Spacer(),
                if (action case final action?) ...[
                  const SizedBox(width: 16),
                  action,
                ],
                if (placeholder == null && !(atStart && atEnd)) ...[
                  const SizedBox(width: 16),
                  for (final (direction, off, icon, label) in [
                    (-1, atStart, FLucideIcons.chevronLeft, 'home.shelf_prev'),
                    (1, atEnd, FLucideIcons.chevronRight, 'home.shelf_next'),
                  ])
                    FButton.icon(
                      variant: .ghost,
                      size: .sm,
                      onPress: off ? null : () => page(direction),
                      child: Icon(icon, semanticLabel: label.i18n),
                    ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (placeholder case final placeholder?)
            placeholder
          else
            SizedBox(
              height: kShelfPosterWidth * 3 / 2 + textHeight,
              child: ClipRect(
                clipper: const _RowClipper(),
                child: ListView.separated(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  clipBehavior: Clip.none,
                  itemCount: itemCount,
                  separatorBuilder: (_, _) => const SizedBox(width: _gap),
                  itemBuilder: (context, i) => SizedBox(
                    width: kShelfPosterWidth,
                    child: itemBuilder(context, i),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Cuts the row at the column edges only; the hover lift and shadow paint
/// above and below it.
class _RowClipper extends CustomClipper<Rect> {
  const _RowClipper();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, -24, size.width, size.height + 24);

  @override
  bool shouldReclip(_RowClipper old) => false;
}

/// Whether the row rests at its start / end; re-measured after each layout.
(bool, bool) _useEdges(ScrollController controller, Object content) {
  final context = useContext();
  final edges = useState((true, true));
  void measure() {
    if (!context.mounted || !controller.hasClients) return;
    final p = controller.position;
    if (!p.hasContentDimensions) return;
    final next = (p.pixels <= 0.5, p.pixels >= p.maxScrollExtent - 0.5);
    if (next != edges.value) edges.value = next;
  }

  useEffect(() {
    controller.addListener(measure);
    return () => controller.removeListener(measure);
  }, [controller]);
  final width = MediaQuery.widthOf(context);
  useEffect(() {
    WidgetsBinding.instance.addPostFrameCallback((_) => measure());
    return null;
  }, [content, width]);
  return edges.value;
}

/// Loading row on the shelf's geometry.
class HomeShelfSkeleton extends StatelessWidget {
  const HomeShelfSkeleton({super.key});

  @override
  Widget build(BuildContext context) => SearchSkeletonPulse(
    child: SizedBox(
      height: DesktopResultCard.heightForWidth(
        kShelfPosterWidth,
        withMeta: true,
      ),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 10,
        separatorBuilder: (_, _) => const SizedBox(width: _gap),
        itemBuilder: (_, _) => const DesktopResultCardSkeleton(
          width: kShelfPosterWidth,
          withMeta: true,
        ),
      ),
    ),
  );
}
