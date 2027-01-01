import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';

/// Selected / hovered fill shared by the top bar and the sidebar. Light themes'
/// `secondary` is 1.07:1 on the page (invisible); this is about 1.25:1, like
/// the dark one.
Color shellSelectedColor(FColors colors) => colors.brightness == Brightness.dark
    ? colors.secondary
    : Color.alphaBlend(
        colors.foreground.withValues(alpha: .1),
        colors.background,
      );

/// The page inside the shell: top bar and sidebar are one surface around it,
/// so the only line is this panel's edge, rounded where the two meet.
class ShellPagePanel extends StatelessWidget {
  const ShellPagePanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final side = BorderSide(color: t.colors.border);
    final radius = BorderRadius.only(topLeft: t.style.borderRadius.lg.topLeft);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border(top: side, left: side),
        borderRadius: radius,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Padding(padding: t.scaffoldStyle.childPadding, child: child),
      ),
    );
  }
}

/// Icon action in the top bar: muted like the sidebar's own actions, the
/// sidebar's selected fill under the pointer.
class ShellIconButton extends StatelessWidget {
  const ShellIconButton({
    super.key,
    required this.label,
    required this.onPress,
    required this.child,
    this.size = 32,
  });

  final double size;

  /// Tooltip and screen-reader name.
  final String label;
  final VoidCallback onPress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return FTooltip(
      tipBuilder: (_, _) => Text(label),
      child: FTappable(
        semanticsLabel: label,
        onPress: onPress,
        builder: (context, states, _) {
          final active =
              states.contains(FTappableVariant.hovered) ||
              states.contains(FTappableVariant.pressed) ||
              states.contains(FTappableVariant.focused);
          return Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: active ? shellSelectedColor(t.colors) : null,
              borderRadius: t.style.borderRadius.sm,
            ),
            child: IconTheme.merge(
              data: IconThemeData(
                size: 18,
                color: active ? t.colors.foreground : t.colors.mutedForeground,
              ),
              child: child,
            ),
          );
        },
      ),
    );
  }
}
