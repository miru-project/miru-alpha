import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

/// One recent-search chip: the query plus a leading × that removes it from the
/// history.
///
/// The × is its own tap target, so picking the query and deleting it stay
/// separate actions instead of fighting over one press.
class SearchHistoryChip extends StatelessWidget {
  const SearchHistoryChip({
    super.key,
    required this.query,
    required this.onPick,
    required this.onRemove,
  });

  final String query;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.muted.withAlpha(102),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          FTappable(
            onPress: onRemove,
            // A bare 12px glyph is a small target on its own; the inset gives
            // it a ~24px square without inflating the chip's height.
            child: Padding(
              padding: const EdgeInsets.fromLTRB(7, 5, 3, 5),
              child: Icon(
                FLucideIcons.x,
                size: 12,
                color: colors.mutedForeground,
              ),
            ),
          ),
          FTappable(
            onPress: onPick,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(1, 4, 10, 4),
              child: Text(query, style: context.theme.typography.body.sm),
            ),
          ),
        ],
      ),
    );
  }
}
