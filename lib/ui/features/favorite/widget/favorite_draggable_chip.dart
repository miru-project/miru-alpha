import 'package:flutter/gestures.dart' show kLongPressTimeout;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/favorite_page_provider.dart';
import 'package:miru_alpha/ui/core/amination/flip_slide.dart';
import 'package:miru_alpha/ui/core/widget/dashed_border.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Short hold once Edit is on (intent is clear); the platform long-press
/// otherwise, so scrolling the list never starts a drag.
const _editDragDelay = Duration(milliseconds: 150);

/// One chip: drag source (long-press, or the knob at once).
class FavoriteDraggableChip extends StatelessWidget {
  const FavoriteDraggableChip({
    super.key,
    required this.group,
    required this.selected,
    required this.editing,
    required this.lifted,
    required this.isFirst,
    required this.isLast,
    required this.onToggle,
    required this.onDelete,
    required this.onMove,
    required this.onDragStart,
    required this.onDragUpdate,
    required this.onDragEnd,
  });

  final FavoriteGroup group;
  final bool selected;
  final bool editing;

  /// This chip is the one being dragged: render its landing hole.
  final bool lifted;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final ValueChanged<int> onMove;
  final VoidCallback onDragStart;
  final ValueChanged<Offset> onDragUpdate;
  final ValueChanged<DraggableDetails> onDragEnd;

  @override
  Widget build(BuildContext context) {
    final key = favoriteGroupKey(group.name);
    final chip = _GroupChip(
      name: group.name,
      selected: selected,
      onToggle: onToggle,
      onDelete: editing ? onDelete : null,
    );
    // Lifted: the hole the chip will drop into — same size, dashed.
    final face = lifted
        ? CustomPaint(
            foregroundPainter: DashedBorderPainter(
              color: context.theme.colors.mutedForeground,
              radius: context.theme.style.borderRadius.md,
            ),
            child: Opacity(opacity: 0, child: chip),
          )
        : chip;
    return Semantics(
      customSemanticsActions: {
        if (!isFirst)
          CustomSemanticsAction(label: 'favorite.move_earlier'.i18n): () =>
              onMove(-1),
        if (!isLast)
          CustomSemanticsAction(label: 'favorite.move_later'.i18n): () =>
              onMove(1),
        CustomSemanticsAction(label: 'common.delete'.i18n): onDelete,
      },
      // Two ways to pick a chip up, one drag: the 6-dot knob grabs at
      // once (a handle reads as "drag me"); anywhere else needs the
      // long-press, so scrolling and tapping stay free.
      child: Stack(
        children: [
          LongPressDraggable<String>(
            data: key,
            delay: editing ? _editDragDelay : kLongPressTimeout,
            hapticFeedbackOnStart: true,
            onDragStarted: onDragStart,
            onDragUpdate: (d) => onDragUpdate(d.globalPosition),
            onDragEnd: onDragEnd,
            feedback: _Lifted(child: chip),
            child: face,
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: _knobHit,
            child: Draggable<String>(
              data: key,
              // Translucent: a tap on the knob still reaches the chip.
              hitTestBehavior: HitTestBehavior.translucent,
              onDragStarted: () {
                HapticFeedback.selectionClick();
                onDragStart();
              },
              onDragUpdate: (d) => onDragUpdate(d.globalPosition),
              onDragEnd: onDragEnd,
              feedback: _Lifted(child: chip),
              child: const SizedBox.expand(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Knob grab area: chip's leading padding + the 16px grip + its gap, so it
/// ends where the label begins.
const _knobHit = 36.0;

/// The dragged copy: lives in the Overlay, so it re-provides the theme,
/// and lifts (scale + shadow) to read as picked up.
class _Lifted extends StatelessWidget {
  const _Lifted({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return FTheme(
      data: context.theme,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 1, end: 1.08),
        duration: motionDuration(context, 160),
        curve: Curves.easeOutBack,
        builder: (context, scale, child) =>
            Transform.scale(scale: scale, child: child),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: context.theme.style.borderRadius.md,
            boxShadow: [
              BoxShadow(
                color: context.theme.colors.foreground.withAlpha(45),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Stock forui chip: solid primary when selected, outline otherwise (fill
/// vs outline, distinct in greyscale — U-21). The leading 6-dot knob is
/// the drag handle; it's the same in both states, so a toggle never
/// reflows the wrap (U-35). [onDelete] (Edit on) adds the × as its own
/// target in the suffix.
class _GroupChip extends StatelessWidget {
  const _GroupChip({
    required this.name,
    required this.selected,
    required this.onToggle,
    this.onDelete,
  });

  final String name;
  final bool selected;
  final VoidCallback onToggle;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FButton(
      variant: selected ? .primary : .outline,
      size: .sm,
      mainAxisSize: .min,
      onPress: onToggle,
      prefix: Icon(
        FLucideIcons.gripVertical,
        // Recedes behind the label (a signifier, not content); muted is
        // already at the 3:1 icon floor, so only the solid chip's is eased.
        color: selected
            ? colors.primaryForeground.withValues(alpha: 0.7)
            : colors.mutedForeground,
      ),
      // Edit: the 28px × box replaces vertical padding (6 + 28 + 6 = the
      // stock 40 touch height), so entering Edit doesn't reflow the rows.
      style: onDelete == null
          ? const .context()
          : .delta(
              contentStyle: FButtonContentStyleDelta.delta(
                padding: EdgeInsetsGeometryDelta.value(
                  const EdgeInsets.fromLTRB(12, 6, 4, 6),
                ),
              ),
            ),
      suffix: onDelete == null
          ? null
          : Semantics(
              button: true,
              label: 'common.delete'.i18n,
              child: FTappable(
                onPress: onDelete,
                // 28×28: Apple's absolute floor, its own target beside
                // the label's.
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: Icon(
                    FLucideIcons.x,
                    size: 16,
                    color: selected
                        ? colors.primaryForeground
                        : colors.mutedForeground,
                  ),
                ),
              ),
            ),
      child: Text(name),
    );
  }
}
