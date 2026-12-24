import 'dart:ui';

import 'package:flutter/widgets.dart';

import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/amination/flip_slide.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';

/// Shared dashboard section primitives: the header every block opens with, the
/// inset empty-state box, and the small overlay chip used on cover images.

/// Section header: 20px semibold title with an optional icon lead and a
/// baseline-aligned trailing counter or action.
class HomeSectionHeader extends StatelessWidget {
  const HomeSectionHeader({
    super.key,
    required this.title,
    this.leading,
    this.titleTrailing,
    this.trailing,
  });

  final String title;
  final IconData? leading;

  /// A compact widget hugging the title text (the trending header's
  /// "Source: AniList" selector). Sits inside the title's own slot, so it
  /// travels with the text — distinct from [trailing], which pins to the
  /// row's right edge.
  final Widget? titleTrailing;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    // The trailing slot must be BOUNDED for its FittedBox to scale down: a
    // Row hands non-flex children unbounded width (flex.dart's
    // _constraintsForNonFlexChild), so an unbounded FittedBox never scales
    // and a wide trailing (long raw i18n keys, large user text scales)
    // overflows the header instead of shrinking. Cap it at 60% of the row —
    // every current trailing is narrower, so nothing visually changes.
    // Fixed row height = the xs action's touch height: headers with and
    // without a trailing action share one height, so every section's
    // header→content gap is identical (U-11).
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxTrailingWidth = constraints.maxWidth * 0.6;
        return SizedBox(
          height: kHomeSectionHeaderHeight,
          child: Row(
            children: [
              if (leading case final icon?) ...[
                Icon(icon, size: 18, color: colors.primary),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.theme.typography.body.lg.copyWith(
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                          height: 1.1,
                        ),
                      ),
                    ),
                    // Non-flex after the Flexible title: the chip hugs the text
                    // when the title is short and the title ellipsises when long.
                    if (titleTrailing case final titleTrailing?) ...[
                      const SizedBox(width: 6),
                      FittedBox(fit: BoxFit.scaleDown, child: titleTrailing),
                    ],
                  ],
                ),
              ),
              if (trailing case final trailing?) ...[
                // Non-flex child AFTER the Expanded title: the title absorbs all
                // slack, so the trailing is pinned to the row's right edge. The
                // old Flexible(child: FittedBox(...)) made the trailing a second
                // flex child — Expanded and Flexible split the leftover width
                // 1:1, so a natural-width pill was laid out at the row's
                // midpoint and never reached the right edge (and the FittedBox's
                // alignment never applied: under loose constraints it sizes to
                // its child, so there is no room to align within).
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: maxTrailingWidth),
                  child: FittedBox(fit: BoxFit.scaleDown, child: trailing),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Header row height: forui xs button touch min height.
const kHomeSectionHeaderHeight = 32.0;

/// forui xs button horizontal padding (touch 10, desktop 8).
double _xsButtonInset(BuildContext context) =>
    context.platformVariant.touch ? 10 : 8;

/// The ONE section-header action: stock forui ghost xs button.
/// The glyph says what a press does (U-29): chevronRight = another page
/// (default), chevronDown = a menu, null = a sheet/dialog (Manage). Shifted right by the button's own padding so
/// the glyph edge — not the invisible ghost box — sits on the page gutter
/// (U-14); the press highlight spills into the gutter instead.
class HomeSectionAction extends StatelessWidget {
  const HomeSectionAction({
    super.key,
    required this.label,
    required this.onPress,
    this.icon = FLucideIcons.chevronRight,
    this.toggled,
  });

  final String label;
  final VoidCallback onPress;
  final IconData? icon;

  /// Set on a two-state action (Edit ⇄ Done): flipping it slides [label]
  /// over — on rolls up, off rolls back down.
  final bool? toggled;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(_xsButtonInset(context), 0),
      child: FButton(
        variant: .ghost,
        size: .xs,
        mainAxisSize: .min,
        onPress: onPress,
        suffix: icon == null ? null : Icon(icon),
        child: switch (toggled) {
          null => Text(label),
          final on => _SlidingLabel(label: label, on: on),
        },
      ),
    );
  }
}

/// Two-state label: the on text enters from below while the off text leaves
/// above, reversed on the way back; the width eases between the two.
class _SlidingLabel extends StatelessWidget {
  const _SlidingLabel({required this.label, required this.on});

  final String label;
  final bool on;

  @override
  Widget build(BuildContext context) {
    final duration = motionDuration(context, 220);
    return ClipRect(
      child: AnimatedSize(
        duration: duration,
        curve: Curves.easeOutCubic,
        alignment: Alignment.centerRight,
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          // Leaving label unpositioned from sizing: width follows the new one.
          layoutBuilder: (current, previous) => Stack(
            clipBehavior: Clip.none,
            children: [
              for (final p in previous) Positioned(top: 0, right: 0, child: p),
              ?current,
            ],
          ),
          transitionBuilder: (child, animation) => SlideTransition(
            position: Tween(
              begin: Offset(0, child.key == const ValueKey(true) ? 1 : -1),
              end: Offset.zero,
            ).animate(animation),
            child: FadeTransition(opacity: animation, child: child),
          ),
          child: Text(label, key: ValueKey(on), maxLines: 1),
        ),
      ),
    );
  }
}

/// Inset empty-state box a section shows instead of its rail. Stretched to the
/// section's full width — inside a `crossAxisAlignment: start` column a card
/// would otherwise shrink to its text.
class HomeEmpty extends StatelessWidget {
  const HomeEmpty({super.key, required this.text, this.action, this.icon});

  final String text;

  /// Optional retry-style affordance rendered under the text.
  final Widget? action;

  /// Optional illustrative glyph above the text (empty-state guidance).
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return MiruCard(
      child: SizedBox(
        width: double.infinity,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon case final icon?) ...[
                Icon(icon, size: 28, color: colors.mutedForeground),
                const SizedBox(height: 8),
              ],
              Text(
                text,
                textAlign: TextAlign.center,
                // 12 touch / 14 desktop (desktop xs2 is 10)
                style:
                    (context.platformVariant.touch
                            ? context.theme.typography.body.xs2
                            : context.theme.typography.body.sm)
                        .copyWith(color: colors.mutedForeground),
              ),
              if (action case final action?) ...[
                const SizedBox(height: 10),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Padding shared by every chip that rides a cover, so a type chip and a
/// source badge in one row have the same height.
const kCoverChipPadding = EdgeInsets.symmetric(horizontal: 8, vertical: 4);

/// Small overlay chip used for type badges, rank badges and scores on covers —
/// an [FBadge] with the mockup's translucent-surface decoration.
class HomeChip extends StatelessWidget {
  const HomeChip({super.key, this.icon, required this.label});

  final IconData? icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    // Frosted glass, not a solid pill: the audit flagged the heavy dark
    // chips as poster-art blockers. A translucent fill over a small-area
    // BackdropFilter keeps the artwork readable underneath.
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: FBadge(
          style: .delta(
            decoration: .boxDelta(
              color: colors.background.withAlpha(165),
              border: Border.fromBorderSide(BorderSide(color: colors.border)),
              borderRadius: BorderRadius.circular(6),
            ),
            padding: EdgeInsetsGeometryDelta.value(kCoverChipPadding),
            labelTextStyle: .delta(
              fontSize: 11,
              height: 1,
              fontWeight: FontWeight.w600,
              color: colors.foreground,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon case final icon?) ...[
                Icon(icon, size: 12, color: colors.foreground),
                const SizedBox(width: 4),
              ],
              Text(label),
            ],
          ),
        ),
      ),
    );
  }
}
