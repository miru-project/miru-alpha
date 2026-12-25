import 'package:flutter/services.dart' show HapticFeedback;
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/amination/flip_slide.dart';
import 'package:miru_alpha/ui/core/widget/dashed_border.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Red dashed drop zone shown above the sheet only while a chip is dragged.
/// Big, full width and far from the chips: easy to hit on purpose, hard to
/// hit by accident; hover deepens it and swaps the copy to "Release".
class FavoriteDeleteZone extends StatelessWidget {
  const FavoriteDeleteZone({super.key, required this.onDelete});

  final ValueChanged<String> onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final radius = context.theme.style.borderRadius.lg;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motionDuration(context, 200),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - t)),
          child: child,
        ),
      ),
      child: DragTarget<String>(
        onWillAcceptWithDetails: (_) {
          HapticFeedback.selectionClick();
          return true;
        },
        onAcceptWithDetails: (d) => onDelete(d.data),
        builder: (context, candidates, _) {
          final hot = candidates.isNotEmpty;
          return AnimatedScale(
            scale: hot ? 1.03 : 1,
            duration: motionDuration(context, 140),
            child: CustomPaint(
              foregroundPainter: DashedBorderPainter(
                color: colors.destructive,
                radius: radius,
              ),
              child: AnimatedContainer(
                duration: motionDuration(context, 140),
                height: 64,
                decoration: BoxDecoration(
                  color: colors.destructive.withAlpha(hot ? 56 : 24),
                  borderRadius: radius,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      FLucideIcons.trash2,
                      size: 18,
                      color: colors.destructive,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        hot
                            ? 'favorite.release_to_delete'.i18n
                            : 'favorite.drop_to_delete'.i18n,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.theme.typography.body.xs.copyWith(
                          color: colors.destructive,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
