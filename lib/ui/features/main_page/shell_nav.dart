import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// The five tabs, in branch order.
List<Widget> _items(FColors colors, int index, {bool rail = false}) {
  Color tint(int i) => i == index ? colors.primary : colors.mutedForeground;
  return [
    for (final (i, (label, icon)) in [
      ('common.home', HomeIcon(color: tint(0), isTriggered: index == 0)),
      ('favorite.name', BookmarkIcon(color: tint(1), isTriggered: index == 1)),
      ('common.search', CompassIcon(color: tint(2), isTriggered: index == 2)),
      (
        'extension.name',
        BlocksPathLoopIcon(color: tint(3), isTriggered: index == 3),
      ),
      (
        'common.settings',
        SettingsIcon(color: tint(4), isTriggered: index == 4),
      ),
    ].indexed)
      FBottomNavigationBarItem(
        key: ValueKey('nav-$i'),
        label: Text(label.i18n),
        icon: rail ? _RailMark(selected: i == index, child: icon) : icon,
      ),
  ];
}

/// Label in one colour, selected or not: the icon alone marks the tab.
/// Press shrinks to 95 %, forui's default is 97.
FBottomNavigationBarItemStyleDelta _itemStyle(
  FThemeData theme, {
  bool rail = false,
}) {
  final colors = theme.colors;
  return FBottomNavigationBarItemStyleDelta.delta(
    spacing: rail ? 4 : null,
    textStyle:
        FVariants<
          FTappableVariantConstraint,
          FTappableVariant,
          TextStyle,
          TextStyleDelta
        >.from(
          // the bar's 10 px is for five labels in a phone's width
          (rail ? theme.typography.body.xs2 : theme.typography.body.xs3)
              .copyWith(color: colors.mutedForeground, height: 1.5),
          variants: {
            [
              FTappableVariant.hovered,
              FTappableVariant.pressed,
            ]: TextStyleDelta.delta(
              color: colors.hover(colors.mutedForeground),
            ),
          },
        ),
    tappableStyle: FTappableStyleDelta.delta(
      motion: FTappableMotionDelta.delta(
        bounceTween: const FImmutableTween<double>(begin: 1.0, end: 0.95),
      ),
    ),
  );
}

/// Phone: tabs along the bottom.
class ShellBottomBar extends StatelessWidget {
  const ShellBottomBar({
    super.key,
    required this.index,
    required this.onChange,
  });

  final int index;
  final ValueChanged<int> onChange;

  @override
  Widget build(BuildContext context) => FBottomNavigationBar(
    style: FBottomNavigationBarStyleDelta.delta(
      itemStyle: _itemStyle(context.theme),
    ),
    index: index,
    onChange: onChange,
    children: _items(context.theme.colors, index),
  );
}

/// Tablet: the same tabs down the left edge, centred where the thumbs are.
class ShellNavRail extends StatelessWidget {
  const ShellNavRail({super.key, required this.index, required this.onChange});

  final int index;
  final ValueChanged<int> onChange;

  static const double width = 80;
  static const double _itemHeight = 68;

  /// Width with the screen's left inset (cutout).
  static double extentOf(BuildContext context) =>
      width + MediaQuery.paddingOf(context).left;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final style = _itemStyle(theme, rail: true)(
      theme.bottomNavigationBarStyle.itemStyle,
    );
    final items = _items(theme.colors, index, rail: true);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colors.background,
        border: Border(right: BorderSide(color: theme.colors.border)),
      ),
      child: SafeArea(
        right: false,
        child: SizedBox(
          width: width,
          // split screen: scrolls once five no longer fit
          child: Center(
            child: SingleChildScrollView(
              child: FTappableGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final (i, item) in items.indexed)
                      ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: _itemHeight,
                          minWidth: width,
                        ),
                        child: FBottomNavigationBarData(
                          itemStyle: style,
                          selected: i == index,
                          index: i,
                          length: items.length,
                          onChange: onChange,
                          child: item,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The open tab by shape, not by colour alone.
class _RailMark extends StatelessWidget {
  const _RailMark({required this.selected, required this.child});

  final bool selected;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150),
    width: 52,
    height: 32,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: context.theme.colors.secondary.withValues(alpha: selected ? 1 : 0),
      borderRadius: context.theme.style.borderRadius.md,
    ),
    child: child,
  );
}
