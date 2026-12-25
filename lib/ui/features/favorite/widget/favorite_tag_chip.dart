import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';

/// Gap between chips, both axes.
const kFavoriteChipGap = 8.0;

/// How many of the edited titles hold a tag.
enum TagHeld { none, some, all }

/// A tag in the editors: tap puts it on the title or takes it off. Size and
/// shape of the manager's chip, but tinted with a check instead of solid:
/// there solid means "filters the page", and a title can hold many.
class FavoriteTagChip extends StatelessWidget {
  const FavoriteTagChip({
    super.key,
    required this.name,
    required this.held,
    required this.onPress,
    this.note,
  });

  final String name;
  final TagHeld held;
  final VoidCallback? onPress;

  /// "3 of 5", for [TagHeld.some].
  final String? note;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final on = held != TagHeld.none;
    final ink = colors.primaryInk;
    return Semantics(
      checked: held == TagHeld.all,
      mixed: held == TagHeld.some,
      child: FButton(
        variant: .outline,
        size: .sm,
        mainAxisSize: .min,
        onPress: onPress,
        style: !on
            ? const .context()
            : .delta(
                decoration: .delta([
                  .base(
                    .shapeDelta(
                      color: ink.withValues(alpha: 0.1),
                      shape: RoundedSuperellipseBorder(
                        borderRadius: context.theme.style.borderRadius.md,
                        side: BorderSide(color: ink.withValues(alpha: 0.5)),
                      ),
                    ),
                  ),
                ]),
              ),
        // Always an icon of one size: a toggle never reflows the wrap.
        prefix: Icon(switch (held) {
          .all => FLucideIcons.check,
          .some => FLucideIcons.minus,
          .none => FLucideIcons.plus,
        }, color: on ? ink : colors.mutedForeground),
        suffix: switch (note) {
          final note? => Text(
            note,
            style: context.theme.typography.body.xs2.copyWith(
              color: colors.mutedForeground,
            ),
          ),
          null => null,
        },
        // FButton's row isn't flexible: a long name must be told to give way.
        child: Flexible(
          child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      ),
    );
  }
}
