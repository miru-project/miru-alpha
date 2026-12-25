// Downloads hub visual primitives — the shared vocabulary the rebuilt hub is
// drawn from. All constants are the values the design reference spells out
// (spacing, chip geometry, hairline, surfaces), kept here so the section
// widgets and the sheets cannot drift apart.
//
// forui FIRST: every control here is an FButton / FBadge / FCard / FProgress /
// FDivider underneath; the plain Containers are surfaces (the design's flat,
// bordered, r10 card) in the same way MiruCard is. No hand-rolled buttons.
import 'package:forui/forui.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Material, Colors;
import 'package:miru_alpha/ui/core/widget/miru_tile.dart';
import 'package:miru_alpha/ui/core/widget/miru_tile_group.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart'
    show DownloadCover, downloadButtonLabel, downloadWarningColor;
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Border color role the design uses ("outline-variant"): forui's border
/// (white @10% on the dark zinc theme) is the hairline every card, row and
/// divider in the design draws.
Color hubHairline(BuildContext context) => context.theme.colors.border;

/// Warning accent for the space-tight state (the theme's download warning).
Color hubWarning(BuildContext context) => downloadWarningColor(context.theme);

/// The design's card surface: 10px radius, 1px hairline, flat (no shadow).
class HubCard extends StatelessWidget {
  const HubCard({super.key, required this.child, this.padding, this.color});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  /// Surface fill; defaults to the card surface (`secondary` in forui).
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return FCard(
      clipBehavior: Clip.antiAlias,
      child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
    );
  }
}

/// The design's hairline divider: full-bleed (no inset), 1px, outline-variant.
class HubHairline extends StatelessWidget {
  const HubHairline({super.key, this.indent = 0});

  /// Left inset (the library rows draw their divider from under the cover).
  final double indent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: SizedBox(
        height: 1,
        child: ColoredBox(color: hubHairline(context)),
      ),
    );
  }
}

/// The overnight guardrail strip: one tappable full-width bordered row.
///
/// Left: wifi glyph + the policy line ("Wi-Fi only · 1,456 queued").
/// Right: warning glyph + the budget line ("~408.3 GB needed · 42.1 GB
/// free"), in the warning colour when the queue cannot fit, muted otherwise.
/// Tapping opens the download preferences.
class HubGuardrailStrip extends StatelessWidget {
  const HubGuardrailStrip({
    super.key,
    required this.summary,
    required this.freeSpace,
    required this.waitingForNetwork,
    required this.onOpenPreferences,
    this.neededText,
    this.tight = false,
  });

  final String summary;
  final String freeSpace;
  final bool waitingForNetwork;
  final VoidCallback onOpenPreferences;

  /// "~408.3 GB needed"; null on an empty/unknown queue.
  final String? neededText;

  /// True when the estimate crosses the free budget: the budget line and its
  /// glyph go amber, the border does not move.
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final warning = hubWarning(context);
    final body = context.theme.typography.body.xs;
    final budgetText = neededText == null
        ? freeSpace
        : '$neededText · $freeSpace';
    return Semantics(
      button: true,
      label: '$summary · $budgetText',
      child: FTappable(
        onPress: onOpenPreferences,
        child: HubCard(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(
                    waitingForNetwork
                        ? FLucideIcons.wifiOff
                        : FLucideIcons.wifi,
                    size: 16,
                    color: waitingForNetwork ? warning : colors.foreground,
                  ),
                  const SizedBox(width: 8),
                  // The policy line ellipsises before the budget line does —
                  // the budget is the number worth reading.
                  Expanded(
                    child: Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: body.copyWith(
                        color: waitingForNetwork ? warning : colors.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (tight) ...[
                    Icon(FLucideIcons.circleAlert, size: 14, color: warning),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    budgetText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: body.copyWith(
                      color: tight ? warning : colors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The attention banner: warning triangle + what failed + a Retry all button.
/// Shown only when [count] > 0.
class HubAttentionBanner extends StatelessWidget {
  const HubAttentionBanner({
    super.key,
    required this.count,
    required this.subtitle,
    required this.onRetryAll,
    this.title,
    this.onOpen,
  });

  final int count;
  final String? title;
  final String subtitle;
  final VoidCallback onRetryAll;

  /// Taps the failed downloads list (the full queue's attention tab). When
  /// set, the banner's text column becomes a button; the Retry all button
  /// keeps its own target.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final warning = hubWarning(context);
    final typography = context.theme.typography;
    final titleStyle = typography.body.xs.copyWith(
      fontWeight: FontWeight.w600,
      color: colors.foreground,
    );
    final subtitleStyle = typography.body.xs2.copyWith(
      color: colors.mutedForeground,
    );
    final textColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title ?? 'download.attention_title'.i18n.fill({'count': '$count'}),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: titleStyle,
        ),
        if (subtitle.isNotEmpty)
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: subtitleStyle,
          ),
      ],
    );
    return HubCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(FLucideIcons.triangleAlert, size: 16, color: warning),
            const SizedBox(width: 8),
            Expanded(
              child: onOpen == null
                  ? textColumn
                  : FTappable(
                      onPress: onOpen,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 44),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: textColumn,
                        ),
                      ),
                    ),
            ),
            const SizedBox(width: 8),
            HubBoxButton(
              label: 'download.retry_all'.i18n,
              onPress: onRetryAll,
              filled: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// A 44-tall r8 box button: [filled] = secondary surface (the design's
/// banner action), otherwise bordered on the card surface.
class HubBoxButton extends StatelessWidget {
  const HubBoxButton({
    super.key,
    required this.label,
    required this.onPress,
    this.filled = false,
    this.destructive = false,
    this.enabled = true,
  });

  final String label;
  final VoidCallback? onPress;
  final bool filled;
  final bool destructive;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final labelWidget = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: typography.body.xs.copyWith(
        fontWeight: FontWeight.w600,
        color: !enabled
            ? colors.mutedForeground
            : destructive
            ? colors.error
            : colors.foreground,
      ),
    );
    return FButton(
      variant: filled ? .secondary : .outline,
      mainAxisSize: .min,
      onPress: enabled ? onPress : null,
      child: labelWidget,
    );
  }
}

/// A 44x44 square icon button: r8, bordered, card/secondary surface.
class HubIconButton extends StatelessWidget {
  const HubIconButton({
    super.key,
    required this.icon,
    required this.onPress,
    required this.semanticLabel,
    this.filled = false,
    this.bordered = true,
    this.iconColor,
    this.enabled = true,
  });

  final IconData icon;
  final VoidCallback? onPress;
  final String semanticLabel;

  /// Filled = the secondary surface (the design's pause/play and row-open
  /// squares); otherwise it sits on the surrounding surface with no fill.
  final bool filled;

  /// Whether to draw the hairline border (the design's in-card squares).
  final bool bordered;
  final Color? iconColor;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FButton.icon(
      variant: filled ? .outline : .ghost,
      size: .md,
      onPress: enabled ? onPress : null,
      semanticsLabel: semanticLabel,
      style: .delta(
        iconContentStyle: .delta(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          padding: const EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
        ),
        decoration: .delta([
          FVariantOperation.base(
            DecorationDelta.boxDelta(
              borderRadius: BorderRadius.circular(8),
              color: filled ? colors.secondary : Colors.transparent,
              border: bordered
                  ? Border.all(color: hubHairline(context))
                  : Border.all(color: Colors.transparent),
            ),
          ),
        ]),
      ),
      child: Icon(
        icon,
        size: 20,
        color: !enabled
            ? colors.mutedForeground
            : iconColor ?? colors.foreground,
      ),
    );
  }
}

/// A ghost 44x44 icon button (no border, no fill) — the header's sliders and
/// the expand chevrons.
class HubGhostIconButton extends StatelessWidget {
  const HubGhostIconButton({
    super.key,
    required this.icon,
    required this.onPress,
    required this.semanticLabel,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback? onPress;
  final String semanticLabel;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FButton.icon(
      variant: .ghost,
      size: .md,
      onPress: onPress,
      semanticsLabel: semanticLabel,
      style: .delta(
        iconContentStyle: .delta(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          padding: const EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
        ),
        decoration: .delta([
          FVariantOperation.base(
            DecorationDelta.boxDelta(borderRadius: BorderRadius.circular(8)),
          ),
        ]),
      ),
      child: Icon(icon, size: 20, color: iconColor ?? colors.foreground),
    );
  }
}

/// The design's format chip: r8 outlined (or filled secondary when [filled]),
/// 11/500 label, `px-2.5` — used for HLS · 1080p / CBZ / EPUB.
class HubFormatChip extends StatelessWidget {
  const HubFormatChip({super.key, required this.label, this.filled = false});

  final String label;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return FBadge(
      variant: filled ? .secondary : .outline,
      // style: .delta(
      //   decoration: .shapeDelta(
      //     color: filled ? colors.secondary : const Color(0x00000000),
      //     shape: RoundedSuperellipseBorder(
      //       side: BorderSide(
      //         color: filled
      //             ? const Color(0x00000000)
      //             : hubHairline(context),
      //       ),
      //       borderRadius: const BorderRadius.all(Radius.circular(8)),
      //     ),
      //   ),
      // ),
      child: Text(
        label,
        maxLines: 1,
        style: context.theme.typography.body.xs2,
        //  TextStyle(
        //   fontSize: 11,
        //   height: 14 / 11,
        //   fontWeight: FontWeight.w500,
        //   color: filled ? colors.foreground : colors.mutedForeground,
        // ),
      ),
    );
  }
}

/// The design's progress bar: 6px tall, r999 track, foreground fill — forui's
/// FDeterminateProgress with the track/fill re-tinted to the design tokens.
class HubProgressBar extends StatelessWidget {
  const HubProgressBar({super.key, required this.value, this.warning = false});

  /// 0..1.
  final double value;

  /// True while the slot is cancel-pending or paused: the fill goes amber.
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final clamped = value.clamp(0.0, 1.0);
    return FDeterminateProgress(
      value: clamped,
      style: .delta(
        constraints: const BoxConstraints(minHeight: 6, maxHeight: 6),
        // The track must read as the bar's extent even at 0%: ~3:1 on the
        // card (secondary was 1.19:1, so an empty bar vanished).
        trackDecoration: DecorationDelta.boxDelta(
          color: colors.mutedForeground.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(999),
        ),
        fillDecoration: DecorationDelta.boxDelta(
          color: warning ? hubWarning(context) : colors.primary,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

/// The section header row: title + muted meta on the left, the door on the
/// right. The door is a 44px ghost button with a trailing chevron for the
/// navigation cases, or an outlined box for the action case (Pause all).
class HubSectionHeader extends StatelessWidget {
  const HubSectionHeader({
    super.key,
    required this.title,
    this.meta,
    this.metaStyle,
    this.onOpen,
    this.doorLabel,
    this.actionLabel,
    this.onAction,
    this.actionEnabled = true,
  }) : assert(
         (onOpen == null) != (onAction == null),
         'A section header has exactly one door: a navigation door or an action.',
       );

  final String title;

  /// The muted figure beside the title (e.g. `2 active · 1,008 left`).
  final String? meta;

  /// Override the meta's colour (amber while a section is in a warning state).
  final TextStyle? metaStyle;

  /// The label for the navigation door (e.g. `View all (1,456)`). Required
  /// when [onOpen] is set.
  final String? doorLabel;

  /// Navigation door: tapping the row (or the chevron) opens the full list.
  final VoidCallback? onOpen;

  /// Action button label (e.g. `Pause all`). When set, [onOpen] is null.
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool actionEnabled;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final titleStyle = typography.display.md.copyWith(
      fontWeight: FontWeight.w600,
      color: colors.foreground,
    );
    final metaText = meta == null
        ? null
        : Text(
            meta!,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.theme.typography.body.xs2.copyWith(
              color: colors.mutedForeground,
            ),
          );
    final label = Expanded(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Flexible(
            child: Text(
              title,
              style: titleStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (metaText != null) ...[
            const SizedBox(width: 8),
            Flexible(child: metaText),
          ],
        ],
      ),
    );

    if (onOpen != null) {
      // The whole row is the door; the label + chevron sit at the far
      // right, as the reference draws it.
      return Semantics(
        button: true,
        label: '$title — $doorLabel',
        child: FTappable(
          onPress: onOpen,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Row(
              children: [
                label,
                const SizedBox(width: 8),
                Text(doorLabel ?? '', style: context.theme.typography.body.sm),
                const SizedBox(width: 2),
                Icon(
                  FLucideIcons.chevronRight,
                  size: 20,
                  color: colors.mutedForeground,
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          label,
          const SizedBox(width: 8),
          HubBoxButton(
            label: actionLabel!,
            onPress: onAction,
            filled: false,
            enabled: actionEnabled,
          ),
        ],
      ),
    );
  }
}

/// The design's list card: one bordered, radius-10 container holding rows
/// separated by full-bleed hairlines.
class HubListCard extends StatelessWidget {
  const HubListCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final out = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) out.add(const HubHairline());
      out.add(children[i]);
    }
    return HubCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: out,
      ),
    );
  }
}

/// The design's bottom-sheet option row: bordered r8 row, leading glyph in a
/// small square, title + hint, trailing glyph or check. Used by the
/// start-slot and switch-source sheets.
class HubSheetOption extends StatelessWidget {
  const HubSheetOption({
    super.key,
    required this.title,
    required this.hint,
    required this.onTap,
    this.leadingIcon,
    this.trailing,
    this.selected = false,
  });

  final String title;
  final String hint;
  final VoidCallback onTap;
  final IconData? leadingIcon;

  /// Trailing widget; defaults to an arrow-left-right glyph.
  final Widget? trailing;

  /// Draws the leading glyph in the primary colour and shows a check.
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    // The design's option row is one tappable row on the sheet's lowest
    // surface, separated by a hairline — forui's FTile is exactly that.
    return FTile(
      onPress: onTap,
      prefix: leadingIcon == null
          ? null
          : Icon(
              leadingIcon,
              size: 18,
              color: selected ? colors.primary : colors.mutedForeground,
            ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.theme.typography.body.sm.copyWith(
          color: colors.foreground,
        ),
      ),
      subtitle: hint.isEmpty
          ? null
          : Text(
              hint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.theme.typography.body.xs.copyWith(
                color: colors.mutedForeground,
              ),
            ),
      suffix:
          trailing ??
          Icon(
            selected ? FLucideIcons.check : FLucideIcons.arrowLeftRight,
            size: 20,
            color: selected ? colors.primary : colors.mutedForeground,
          ),
    );
  }
}

/// The sheet chrome shared by the three sheets: drag handle, title row with
/// close button, and a max-width body column. Matches the design's
/// rounded-t-14 sheet with a 36x4 grabber.
class HubSheetScaffold extends StatelessWidget {
  const HubSheetScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onClose,
    required this.child,
    this.closeLabel,
    this.footer,
  });

  final String title;
  final String? subtitle;
  final VoidCallback onClose;
  final Widget child;
  final String? closeLabel;

  /// The sheet's action bar — the prefs sheet's Confirm. Pinned BELOW the
  /// scrollable body so the action never scrolls away.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    // Surface outside the inset: it runs on under the gesture bar.
    return Material(
      color: colors.card,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: colors.mutedForeground.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
              child: Row(
                // A lone title sits level with the close button.
                crossAxisAlignment: subtitle == null
                    ? CrossAxisAlignment.center
                    : CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.sm.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colors.foreground,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            subtitle!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: typography.body.xs2.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  HubGhostIconButton(
                    icon: FLucideIcons.x,
                    onPress: onClose,
                    semanticLabel: closeLabel ?? 'common.close'.i18n,
                    iconColor: colors.mutedForeground,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  footer == null ? 20 : 8,
                ),
                child: child,
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: SizedBox(width: double.infinity, child: footer!),
              ),
          ],
        ),
      ),
    );
  }
}

/// The design's list row inside a [HubListCard]: cover, two/three text lines,
/// trailing widget.
///
/// [leading] is the cover (40x56 r2 + hairline) or a custom leading (the
/// queue's grip). [title], [line], [meta] map the design's three text
/// slots; [trailing] the right-hand controls.
/// The design's 40x56 cover with a hairline r2 frame.
class HubCover extends StatelessWidget {
  const HubCover({
    super.key,
    required this.url,
    required this.title,
    this.width = 40,
    this.height = 56,
  });

  final String url;
  final String title;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    // The cover SLOT: the placeholder under the network image, so the
    // artwork column never reads as empty space.
    return DownloadCover(
      url: url,
      title: title,
      width: width,
      height: height,
      borderRadius: 2,
    );
  }
}

/// The shadow a dragged row picks up, shared by both lists' drag proxies.
///
/// The lift is the ONLY thing the drag adds: the framework's default
/// proxy wraps the row in a bare `Material(elevation: 6)` — a second
/// surface painted in the Material default rather than the forui card
/// colour the row rests on. A shadow carries the same "picked up"
/// signal without a surface.
Widget _dragLift(Widget child, Animation<double> animation) {
  return AnimatedBuilder(
    animation: animation,
    builder: (context, child) {
      final t = Curves.easeInOut.transform(animation.value);
      final colors = context.theme.colors;
      return DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(
              color: colors.foreground.withAlpha((45 * t).round()),
              blurRadius: 12 * t,
              offset: Offset(0, 4 * t),
            ),
          ],
        ),
        child: child,
      );
    },
    child: child,
  );
}

/// The Up Next rows' drag proxy: the row keeps the list card's surface,
/// plus the lift.
Widget hubQueueDragProxy(
  Widget child,
  int index,
  Animation<double> animation,
) => _dragLift(HubCard(child: child), animation);

/// The full-queue cards' drag proxy: the card paints its own surface, so
/// the proxy adds the lift and nothing else.
Widget fullQueueCardDragProxy(
  Widget child,
  int index,
  Animation<double> animation,
) => _dragLift(child, animation);

/// The design's drag grip: six dots (2 columns x 3 rows) 16x16, muted.
/// Drawn (not an icon font glyph) so it never depends on the icon font.
class HubGripIcon extends StatelessWidget {
  const HubGripIcon({super.key, this.size = 16, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.theme.colors.mutedForeground;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _HubGripPainter(c)),
    );
  }
}

class _HubGripPainter extends CustomPainter {
  const _HubGripPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    // Two columns x three rows of 2px dots, centred.
    const dot = 2.0;
    final xs = [size.width / 2 - 3, size.width / 2 + 3];
    final ys = [size.height / 2 - 5, size.height / 2, size.height / 2 + 5];
    for (final x in xs) {
      for (final y in ys) {
        canvas.drawCircle(Offset(x, y), dot / 2, paint);
      }
    }
  }

  @override
  bool shouldRepaint(_HubGripPainter oldDelegate) => oldDelegate.color != color;
}

/// The design's active-download slot card: cover, title + done/total badge,
/// unit line + format chip, 6px progress, meta line, pause/expand controls,
/// and the expandable transfer panel.
class HubSlotCard extends StatelessWidget {
  const HubSlotCard({
    super.key,
    required this.title,
    required this.coverUrl,
    required this.batchDone,
    required this.batchTotal,
    required this.unitLabel,
    required this.unitTitle,
    required this.extLabel,
    required this.formatLabel,
    required this.progress,
    required this.metaText,
    required this.rateText,
    required this.transferLabel,
    required this.nextUnitLabel,
    required this.sizeDetail,
    required this.backlogText,
    required this.paused,
    required this.canceling,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onTogglePause,
    required this.onCancel,
    required this.onSwitchSource,
    required this.onOpenDetail,
    this.onOpenBacklog,
  });

  final String title;
  final String coverUrl;
  final int batchDone;
  final int batchTotal;
  final String unitLabel;
  final String unitTitle;
  final String extLabel;
  final String formatLabel;

  /// 0..1.
  final double progress;

  /// `248 / 384 MB · 44s left` — the running line.
  final String metaText;
  final String rateText;
  final String transferLabel;
  final String nextUnitLabel;
  final String sizeDetail;

  /// `1 active · 999 queued` — the series backlog line.
  final String backlogText;

  final bool paused;
  final bool canceling;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final VoidCallback onTogglePause;
  final VoidCallback onCancel;
  final VoidCallback onSwitchSource;
  final VoidCallback onOpenDetail;

  /// Opens the full queue scrolled to this series' backlog (the "N queued"
  /// link). Null renders the figure as plain meta.
  final VoidCallback? onOpenBacklog;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final warn = canceling || paused;
    final percent = (progress * 100).round();
    final mono = context.theme.typography.body.xs2;

    final titleStyle = typography.body.sm.copyWith(
      fontWeight: FontWeight.w600,
      color: colors.foreground,
    );
    final bodyStyle = typography.body.xs2.copyWith(
      color: colors.mutedForeground,
    );
    final statusColor = warn ? hubWarning(context) : colors.mutedForeground;

    return ContextMenuRegion(
      label: title,
      actions: _slotActions,
      builder: (context, open) => Opacity(
        opacity: canceling ? 0.8 : 1,
        child: FCard(
          clipBehavior: Clip.antiAlias,
          // style: .delta(
          //   decoration: .shapeDelta(
          //     shape: RoundedSuperellipseBorder(
          //       side: BorderSide(color: border),
          //       borderRadius: BorderRadius.circular(10),
          //     ),
          //     color: colors.card,
          //   ),
          // ),
          // The WHOLE card is the target (tile convention): the host wires
          // the tap to expand/collapse the details (the chevron is its visible
          // twin); long-press lists every action. The pause and chevron
          // buttons inside win their own taps.
          child: FTappable(
            semanticsLabel: title,
            onPress: onOpenDetail,
            onLongPress: open,
            child: ContextMenuTarget(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  12,
                  12,
                  12,
                  expanded && onOpenBacklog != null
                      ? 12
                      : (onOpenBacklog != null ? 2 : 12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: ExcludeSemantics(
                            child: Row(
                              crossAxisAlignment: .start,
                              children: [
                                HubCover(url: coverUrl, title: title),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: titleStyle,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '$unitLabel · $extLabel',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: bodyStyle,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // One play/pause species across the hub: the ghost 44px
                        // icon the Up Next rows use.
                        HubGhostIconButton(
                          icon: paused ? FLucideIcons.play : FLucideIcons.pause,
                          onPress: canceling ? null : onTogglePause,
                          semanticLabel: paused
                              ? 'download.resume_slot'.i18n.fill({
                                  'title': title,
                                })
                              : 'download.pause_slot'.i18n.fill({
                                  'title': title,
                                }),
                        ),
                        const SizedBox(width: 8),
                        HubGhostIconButton(
                          icon: expanded
                              ? FLucideIcons.chevronUp
                              : FLucideIcons.chevronDown,
                          onPress: onToggleExpanded,
                          semanticLabel: 'download.details_for'.i18n.fill({
                            'title': title,
                          }),
                          iconColor: colors.mutedForeground,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: HubProgressBar(value: progress, warning: warn),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$percent%',
                          style: context.theme.typography.body.xs.copyWith(
                            color: colors.foreground,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: onOpenBacklog != null ? 0 : 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            canceling
                                ? 'download.canceling_slot'.i18n
                                : paused
                                ? 'download.paused_slot_held'.i18n
                                : metaText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: mono.copyWith(color: statusColor),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // "N queued >" -- a real link into the full queue at this
                        // series; the 44px band keeps it a full touch target
                        // without growing the row.
                        if (onOpenBacklog == null)
                          Text(
                            backlogText,
                            style: mono.copyWith(color: colors.mutedForeground),
                          )
                        else
                          FTappable(
                            semanticsLabel: backlogText,
                            onPress: onOpenBacklog,
                            child: SizedBox(
                              height: 44,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 12),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      backlogText,
                                      style: mono.copyWith(
                                        color: colors.foreground,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      FLucideIcons.chevronRight,
                                      size: 14,
                                      color: colors.mutedForeground,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    // Expand/collapse animates instead of jumping (~200ms; zero
                    // when the OS asks for reduced motion).
                    AnimatedSize(
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: expanded
                          ? Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: _HubSlotDetail(
                                unitLabel: unitLabel,
                                unitTitle: unitTitle,
                                rateText: paused ? '' : rateText,
                                extLabel: extLabel,
                                nextUnitLabel: nextUnitLabel,
                                onSwitchSource: onSwitchSource,
                                onCancel: onCancel,
                                canceling: canceling,
                              ),
                            )
                          : const SizedBox(width: double.infinity),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<ContextMenuAction> _slotActions() {
    return [
      if (!canceling)
        ContextMenuAction(
          label: paused
              ? 'download.resume_slot'.i18n.fill({'title': unitLabel})
              : 'download.pause_slot'.i18n.fill({'title': unitLabel}),
          icon: paused ? FLucideIcons.play : FLucideIcons.pause,
          onPress: onTogglePause,
        ),
      ContextMenuAction(
        label: 'download.switch_source'.i18n,
        icon: FLucideIcons.refreshCw,
        onPress: onSwitchSource,
      ),
      if (!canceling)
        ContextMenuAction(
          label: 'download.cancel_slot'.i18n.fill({'title': unitLabel}),
          icon: FLucideIcons.circleX,
          onPress: onCancel,
          destructive: true,
        ),
    ];
  }
}

/// The expanded half of the slot card: the running unit, its transfer
/// figures and the two actions the design draws inside it.
///
/// The skeleton — one bordered inset surface, hairline dividers between the
/// bands, each band a `leading-less` row with a flexing title and optional
/// trailing — is the core [MiruTileGroup]/[MiruTile] pair; this widget only
/// composes the download-specific slot content.
class _HubSlotDetail extends StatelessWidget {
  const _HubSlotDetail({
    required this.unitLabel,
    required this.unitTitle,
    required this.rateText,
    required this.extLabel,
    required this.nextUnitLabel,
    required this.onSwitchSource,
    required this.onCancel,
    required this.canceling,
  });

  final String unitLabel;
  final String unitTitle;
  final String rateText;
  final String extLabel;
  final String nextUnitLabel;
  final VoidCallback onSwitchSource;
  final VoidCallback onCancel;
  final bool canceling;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final muted = typography.body.xs2.copyWith(color: colors.mutedForeground);
    final unit = unitTitle.isEmpty ? unitLabel : '$unitLabel · $unitTitle';
    // Only what the collapsed card does NOT already say: which unit is
    // running, how fast and from where, and what follows it. The transfer
    // figure (bytes / ETA) stays on the card's meta line -- it used to be
    // printed three times. No inset panel either: one divider on the card
    // itself instead of a bordered box inside a bordered card.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FDivider(
          style: .delta(
            padding: EdgeInsetsGeometryDelta.value(EdgeInsets.zero),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                unit,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: typography.body.xs.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.foreground,
                ),
              ),
            ),
            if (rateText.isNotEmpty) ...[
              const SizedBox(width: 12),
              Text(
                extLabel.isEmpty
                    ? rateText
                    : 'download.rate_from'.i18n.fill({
                        'rate': rateText,
                        'source': extLabel,
                      }),
                style: muted,
              ),
            ],
          ],
        ),
        if (nextUnitLabel.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '${'download.next_in_slot'.i18n}  '),
                TextSpan(
                  text: nextUnitLabel,
                  style: TextStyle(color: colors.foreground),
                ),
              ],
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: muted,
          ),
        ],
        const SizedBox(height: 12),
        // Two equal actions with a 12px gap; each label names what it acts
        // on, and long labels ellipsise inside their half.
        Row(
          children: [
            Expanded(
              child: FButton(
                variant: .outline,
                onPress: canceling ? null : onSwitchSource,
                prefix: const Icon(FLucideIcons.refreshCw),
                // A flexible label: forui's content row is fixed, so a
                // plain Text overflowed its half instead of ellipsising.
                builder: downloadButtonLabel('download.switch_source'.i18n),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FButton(
                variant: .destructive,
                onPress: canceling ? null : onCancel,
                prefix: const Icon(FLucideIcons.circleX),
                builder: downloadButtonLabel(
                  canceling
                      ? 'download.canceling_slot'.i18n
                      : 'common.cancel'.i18n,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String hubThousands(int n) {
  final s = n.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
    buf.write(s[i]);
  }
  return (n < 0 ? '-' : '') + buf.toString();
}

class HubQueueRow extends StatelessWidget {
  const HubQueueRow({
    super.key,
    required this.title,
    required this.meta,
    required this.onToggleStart,
    required this.onRemove,
    required this.onOpen,
    this.onMoveToTop,
    this.dragIndex,
    this.dragging = false,
    this.paused = false,
    this.showDivider = false,
  });

  final String title;

  /// `18 episodes · 6.4 GB · 2 sources · MP4 · 1080p` — mono, muted.
  final String meta;

  final VoidCallback onToggleStart;
  final VoidCallback onRemove;
  final VoidCallback onOpen;

  /// Null hides the chevrons-up button (it is only meaningful for rank > 0).
  final VoidCallback? onMoveToTop;

  /// The index this row holds in the owning ReorderableListView, or null
  /// when the list is not drag-enabled for it. The row builds its OWN
  /// grab band from it: the grip and the rank chip ride inside ONE
  /// ReorderableDragStartListener, so the drag starts anywhere along the
  /// tile's front edge — a 16px dots-only target is not a target anyone
  /// finds.
  final int? dragIndex;

  final bool dragging;

  /// A held entry that overflowed the Downloading cap: rendered with a
  /// muted "Paused" chip so the state survives the move out of the card.
  final bool paused;

  /// Draws the hairline UNDER this row.
  ///
  /// The rule belongs to the ROW, not to the list: the list's children are
  /// the rows alone, because the reorderable list gives every child the
  /// same extent — a hairline as a list child is stretched into a full
  /// empty row (the queue grew a blank band between every pair of rows).
  /// As the row's own footer the rule stays a 1px line.
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final bodyStyle = typography.body.sm.copyWith(
      fontWeight: FontWeight.w600,
      color: colors.foreground,
    );
    return Material(
      color: dragging ? colors.secondary : Colors.transparent,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ContextMenuRegion(
            label: title,
            actions: _actions,
            builder: (context, open) => ContextMenuTarget(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // The row's FRONT THUMB: the grip, one drag listener (see
                    // [dragIndex]). The `#n` rank chip that used to lead beside
                    // it is GONE — the queue is the user's own order (which a
                    // drag sets), so a printed rank lied the moment anything
                    // moved; "Next · Paused" carries the state instead.
                    if (dragIndex != null)
                      Semantics(
                        button: true,
                        label: 'accessibility.reorder'.i18n,
                        child: ReorderableDragStartListener(
                          index: dragIndex!,
                          // OPAQUE: the listener's hit area defers to its
                          // children, so the band's gaps delivered no
                          // pointer-down at all — a drag started beside the dots
                          // looked like a dead control. A GestureDetector with no
                          // callbacks adds no recognizer; it only makes the
                          // band's whole box a hit target.
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            // A THUMB-SIZED band: 56x56 around a 20px grip. The
                            // 16px dots alone is a mouse target; on a touch
                            // screen the finger needs the whole leading edge.
                            child: const SizedBox(
                              width: 56,
                              height: 56,
                              child: Center(child: HubGripIcon(size: 20)),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FTappable(
                        style: .delta(
                          motion: .delta(
                            bounceTween: FTappableMotion.noBounceTween,
                          ),
                        ),
                        semanticsLabel: title,
                        onPress: onOpen,
                        onLongPress: open,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: bodyStyle,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                meta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.theme.typography.body.xs2
                                    .copyWith(color: colors.mutedForeground),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // ONE visible action (start now) + the overflow that holds
                    // the rest; Remove no longer sits flush against Play.
                    HubGhostIconButton(
                      icon: FLucideIcons.play,
                      onPress: onToggleStart,
                      semanticLabel: paused
                          ? 'download.resume_slot'.i18n.fill({'title': title})
                          : 'download.start_batch'.i18n.fill({'title': title}),
                      iconColor: colors.foreground,
                    ),
                    const SizedBox(width: 8),
                    HubGhostIconButton(
                      icon: FLucideIcons.ellipsis,
                      onPress: open,
                      semanticLabel: 'download.more_actions_for'.i18n.fill({
                        'title': title,
                      }),
                      iconColor: colors.mutedForeground,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // The row's own hairline: the card is one surface, so its tiles
          // read as one list instead of stacked cards.
          if (showDivider) const HubHairline(),
        ],
      ),
    );
  }

  List<ContextMenuAction> _actions() {
    return [
      ContextMenuAction(
        label: paused ? 'common.resume'.i18n : 'download.start'.i18n,
        icon: FLucideIcons.play,
        onPress: onToggleStart,
      ),
      if (onMoveToTop != null)
        ContextMenuAction(
          label: 'download.move_to_top_short'.i18n,
          icon: FLucideIcons.chevronsUp,
          onPress: onMoveToTop!,
        ),
      ContextMenuAction(
        label: 'download.remove_short'.i18n,
        icon: FLucideIcons.x,
        onPress: onRemove,
        destructive: true,
      ),
    ];
  }
}

/// The design's recent-offline row: cover, title, `ext · FORMAT · count ·
/// size`, and a trailing open button.
class HubLibraryRow extends StatelessWidget {
  const HubLibraryRow({
    super.key,
    required this.coverUrl,
    required this.title,
    required this.extLabel,
    required this.formatLabel,
    required this.summary,
    required this.openLabel,
    required this.onOpen,
    required this.onTap,
    this.isVideo = true,
  });

  final String coverUrl;
  final String title;
  final String extLabel;
  final String formatLabel;

  /// `12 episodes · 4.2 GB`
  final String summary;

  final String openLabel;
  final VoidCallback onOpen;
  final VoidCallback onTap;
  final bool isVideo;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return FTappable(
      onPress: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 80),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              HubCover(url: coverUrl, title: title),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: typography.body.sm.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colors.foreground,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            extLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.theme.typography.body.xs.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        HubFormatChip(label: formatLabel),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.theme.typography.body.xs2.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              HubIconButton(
                icon: isVideo ? FLucideIcons.play : FLucideIcons.bookOpen,
                onPress: onOpen,
                semanticLabel: openLabel,
                filled: true,
                bordered: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
