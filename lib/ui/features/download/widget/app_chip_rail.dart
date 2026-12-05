import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The rail's height: the 44px touch target the pills sit in.
const double kAppChipRailHeight = 44;

/// The app's chip rail: a horizontally scrolling set of filter pills, a 1px
/// divider, then a pinned action at the right end.
///
/// This is the Favorites tab's own tag-rail shape, and the Downloads screens
/// now use the SAME component rather than each drawing its own row — the
/// favorite's rail was the app's reference, so copying its structure (not
/// just its pill widget) is what makes the two read as one app.
///
/// The divider matters: without it the pinned action reads as another chip
/// instead of a distinct control, and the eye has no cue that the scroll
/// ends there.
///
/// The gradient behind the action is the same fade the favorite uses: the
/// scrolling pills pass UNDER it, so the fade tells the reader the row
/// continues to the left.
class AppChipRail extends StatelessWidget {
  const AppChipRail({
    super.key,
    required this.children,
    this.action,
    this.actionPadding = const EdgeInsets.only(right: 8, left: 20),
  });

  /// The scrolling filter pills.
  final List<Widget> children;

  /// The pinned action at the right end (a sort control, a filter button).
  /// Null draws the pills alone.
  final Widget? action;

  final EdgeInsetsGeometry actionPadding;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    // A horizontal ListView inside a Row needs a BOUNDED height: the Row
    // gives its children the incoming cross-axis constraint, which is
    // unbounded inside a sliver. The rail owns its own 44px height so the
    // scroll view always has one.
    return SizedBox(
      height: kAppChipRailHeight,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: children.length,
              separatorBuilder: (_, _) => const SizedBox(width: 6),
              itemBuilder: (context, index) {
                final child = children[index];
                // The 44px wrapper is the touch target; the pill inside keeps
                // the app's standard 28px content height, exactly as the
                // Favorites tab's tag rail does it.
                return SizedBox(height: 44, child: Center(child: child));
              },
            ),
          ),
          if (action != null) ...[
            // The vertical divider between the scrolling pills and the
            // pinned action, at the end — it separates the two facets so the
            // action reads as a distinct control, not another chip.
            Container(
              width: 1,
              height: 20,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              color: colors.border,
            ),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    colors.background.withAlpha(0),
                    colors.background.withAlpha(180),
                    colors.background,
                  ],
                  stops: const [0.0, 0.5, 1.0],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
              ),
              padding: actionPadding,
              child: Center(child: action),
            ),
          ],
        ],
      ),
    );
  }
}

/// A filter pill at the app's standard height, wrapped for the rail.
///
/// The app has ONE chip component ([SearchPill]) and one chip height. These
/// screens used a bespoke 36px pill, which made the same component read as
/// two different controls across the app.
class AppFilterPill extends StatelessWidget {
  const AppFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.count,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? count;

  @override
  Widget build(BuildContext context) {
    return SearchPill(
      label: label,
      selected: selected,
      onTap: onTap,
      count: count,
    );
  }
}

/// The divider-and-action pair the Downloads rails end with.
///
/// It is the Favorites tab's "Filter" control shape, so the same action
/// reads the same way on both tabs.
class AppRailActionButton extends StatelessWidget {
  const AppRailActionButton({
    super.key,
    required this.onPress,
    required this.label,
    this.icon,
  });

  final VoidCallback onPress;
  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final radius = context.theme.style.borderRadius.md;
    return FTappable(
      onPress: onPress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: colors.muted.withAlpha(40),
          borderRadius: radius,
          border: Border.all(color: colors.border, width: 1),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: colors.foreground),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: context.theme.typography.body.xs.copyWith(
                color: colors.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The i18n key for the shared rail's action label.
String get appRailFilterLabel => 'common.filter'.i18n;
