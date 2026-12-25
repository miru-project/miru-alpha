import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';

/// A filter that is plainly on or off: on, it takes the soft accent tint the
/// current row and the tag chips have. No colour of its own.
class EpisodeFilterPill extends StatelessWidget {
  const EpisodeFilterPill({
    super.key,
    required this.onPress,
    this.label,
    this.icon,
    this.semanticsLabel,
    this.selected = false,
  });

  final String? label;
  final IconData? icon;
  final String? semanticsLabel;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final accent = colors.primaryInk;
    final ink = colors.foreground;
    return FTappable(
      selected: selected,
      semanticsLabel: semanticsLabel,
      onPress: onPress,
      // Drawn 36 high, hit over the whole bar.
      child: Container(
        height: 44,
        alignment: Alignment.center,
        child: Container(
          height: 36,
          constraints: const BoxConstraints(minWidth: 40),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.14) : colors.secondary,
            // Always there, so a toggle never shifts the label.
            border: Border.all(
              color: selected
                  ? accent.withValues(alpha: 0.6)
                  : colors.secondary,
            ),
            borderRadius: context.theme.style.borderRadius.md,
          ),
          child: switch (label) {
            final label? => Text(
              label,
              style: context.theme.typography.body.xs.copyWith(
                color: ink,
                fontWeight: FontWeight.w500,
              ),
            ),
            null => Icon(icon, size: 16, color: ink),
          },
        ),
      ),
    );
  }
}
