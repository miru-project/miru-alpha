import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// What a player control is called and, where it has one, its key.
class PlayerTip extends StatelessWidget {
  const PlayerTip(
    this.name, {
    super.key,
    required this.child,
    this.shortcut,
    this.below = false,
    this.enabled = true,
  });

  final String name;
  final String? shortcut;

  /// For controls at the top edge.
  final bool below;

  /// False where the name is on the control already.
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) => FTooltip(
    hover: enabled,
    longPress: enabled,
    tipAnchor: below ? Alignment.topCenter : Alignment.bottomCenter,
    childAnchor: below ? Alignment.bottomCenter : Alignment.topCenter,
    tipBuilder: (context, _) {
      final FThemeData(:colors, :typography) = context.theme;
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          Text(name),
          if (shortcut case final shortcut?)
            // the tip is painted in inverse colours
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.background.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                child: Text(
                  shortcut,
                  style: typography.body.xs.copyWith(
                    color: colors.background,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      );
    },
    child: child,
  );
}
