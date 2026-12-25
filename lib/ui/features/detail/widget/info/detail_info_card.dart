import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';

/// A card that opens its panel below: mark, name, and in short how things
/// stand.
class DetailInfoCard extends StatelessWidget {
  const DetailInfoCard({
    super.key,
    required this.mark,
    required this.label,
    required this.open,
    required this.onPress,
    required this.state,
  });

  final Widget mark;
  final String label;

  /// "Tracking · 3/12", "24 members".
  final String state;
  final bool open;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final text = context.theme.typography.body;
    return Semantics(
      expanded: open,
      child: FTappable(
        onPress: () {
          context.theme.hapticFeedback.selectionClick();
          onPress();
        },
        child: MiruCard(
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                mark,
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.sm.copyWith(
                          color: colors.foreground,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        state,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.xs.copyWith(color: colors.mutedForeground),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                AnimatedRotation(
                  turns: open ? 0.5 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    FLucideIcons.chevronDown,
                    size: 16,
                    color: colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
