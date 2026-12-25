import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';

/// Score text: whole numbers without a trailing ".0".
String trackerScoreText(double score) =>
    score % 1 == 0 ? '${score.toInt()}' : '$score';

/// One of the list statuses; the filled one is the title's.
class TrackerStatusPill extends StatelessWidget {
  const TrackerStatusPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onPress,
  });

  final String label;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) =>
      _TrackerChip(label: label, selected: selected, onPress: onPress);
}

/// The current score, opening its editor.
class TrackerScoreButton extends StatelessWidget {
  const TrackerScoreButton({
    super.key,
    required this.score,
    required this.onPress,
  });

  final double score;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => _TrackerChip(
    icon: FLucideIcons.star,
    label: score > 0 ? trackerScoreText(score) : 'tracking.rate'.i18n,
    onPress: onPress,
  );
}

/// Drawn 32 high, hit over 44.
class _TrackerChip extends StatelessWidget {
  const _TrackerChip({
    required this.label,
    required this.onPress,
    this.icon,
    this.selected = false,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final accent = colors.primaryInk;
    return FTappable(
      selected: selected,
      onPress: () {
        context.theme.hapticFeedback.selectionClick();
        onPress();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Container(
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: selected ? accent.withValues(alpha: 0.14) : null,
            border: Border.all(
              color: selected ? accent.withValues(alpha: 0.6) : colors.border,
            ),
            borderRadius: context.theme.style.borderRadius.md,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              if (icon case final icon?)
                Icon(icon, size: 14, color: colors.mutedForeground),
              Text(
                label,
                style: context.theme.typography.body.xs.copyWith(
                  color: colors.foreground,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
