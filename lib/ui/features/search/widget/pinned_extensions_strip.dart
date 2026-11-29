import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/widget/small_badge.dart';
import 'package:miru_alpha/ui/features/extension/widget/text_cover.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Most pinned pills shown inline before the rest move into the overflow
/// menu. A width budget rather than a count: each pill is measured at its
/// natural width and the row keeps as many as fit beside the overflow
/// trigger, so a wide pane shows six or more and a narrow one shows three.
const int kPinnedRailMaxCap = 8;

const double _kPillHeight = 30;
const double _kPillGap = 6;

/// Single-line pinned-source rail: one pill per pinned extension, the rest
/// behind a forui [FPopoverMenu]. Fixed 36px footprint regardless of pin
/// count, so the results below never move when the pin set grows.
///
/// [pinned] lets a frontend-only host (the Widgetbook prototype, which has
/// no [ProviderScope]) drive the rail with fixtures; the app passes nothing
/// and the rail reads the provider.
class PinnedExtensionsStrip extends ConsumerWidget {
  const PinnedExtensionsStrip({
    super.key,
    required this.onSelect,
    this.activePackageName,
    this.pinned,
    this.showLabel = true,
  });

  /// Scopes the query to the tapped source.
  final ValueChanged<ExtensionMeta> onSelect;

  /// Source the query is currently scoped to (rendered inverted).
  final String? activePackageName;

  /// Fixture override for the pinned set (frontend-only hosts).
  final List<ExtensionMeta>? pinned;

  /// Whether to prefix the rail with the "Pinned:" label. The merged
  /// results row already carries a Pinned scope segment, so the label is
  /// dropped there to avoid the duplicate.
  final bool showLabel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Fixture hosts (Widgetbook) have no ProviderScope, so the provider is
    // only read when no fixture set was supplied.
    final fixtures = this.pinned;
    final state = fixtures != null ? null : ref.watch(searchPageProvider);
    final pinned =
        fixtures ??
        state!.visibleMetaData
            .where((e) => state.existedPinnedExtensions.contains(e.packageName))
            .toList();

    return SizedBox(
      height: 36,
      child: Row(
        children: [
          Icon(
            FLucideIcons.pin,
            size: 13,
            color: context.theme.colors.mutedForeground,
          ),
          if (showLabel) ...[
            const SizedBox(width: 6),
            Text(
              'extension.pinned'.i18n,
              style: context.theme.typography.body.md.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: pinned.isEmpty
                ? Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'search.no_pinned'.i18n,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.theme.typography.body.md.copyWith(
                        color: context.theme.colors.mutedForeground,
                      ),
                    ),
                  )
                : _PinnedRail(
                    pinned: pinned,
                    activePackageName: activePackageName,
                    onSelect: onSelect,
                  ),
          ),
        ],
      ),
    );
  }
}

/// Splits the pinned set into the inline row and the overflow menu at the
/// width the row actually has.
class _PinnedRail extends HookConsumerWidget {
  const _PinnedRail({
    required this.pinned,
    required this.activePackageName,
    required this.onSelect,
  });

  final List<ExtensionMeta> pinned;
  final String? activePackageName;
  final ValueChanged<ExtensionMeta> onSelect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final available =
            constraints.maxWidth - _overflowWidth(context) - _kPillGap;
        final fit = <int>[];
        var used = 0.0;
        for (var i = 0; i < pinned.length && i < kPinnedRailMaxCap; i++) {
          final width = _pillWidth(context, pinned[i].name);
          final step = i == 0 ? 0.0 : _kPillGap;
          if (used + width + step > available) break;
          used += width + step;
          fit.add(i);
        }
        // Always at least one pill inline; the rest go to the menu.
        final shownCount = fit.isEmpty ? 1 : fit.length;
        final shown = pinned.take(shownCount).toList();
        final overflow = pinned.skip(shownCount).toList();

        return Row(
          children: [
            for (final meta in shown)
              Padding(
                padding: const EdgeInsets.only(right: _kPillGap),
                child: _PinnedPill(
                  meta: meta,
                  selected: meta.packageName == activePackageName,
                  onTap: () => onSelect(meta),
                ),
              ),
            if (overflow.isNotEmpty)
              _PinnedOverflow(
                overflow: overflow,
                activePackageName: activePackageName,
                onSelect: onSelect,
              ),
          ],
        );
      },
    );
  }

  static double _overflowWidth(BuildContext context) =>
      _pillWidth(context, '+8');

  static double _pillWidth(BuildContext context, String label) {
    final style = context.theme.typography.body.md.copyWith(
      fontWeight: FontWeight.w500,
    );
    final text = (TextPainter(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      maxLines: 1,
    )..layout()).width;
    // 18px icon tile + 6px gap + 20px horizontal padding + 2px border,
    // plus a 4px rounding slack — an under-reserved budget squeezes the
    // last inline pill past the rail's edge (overflow at body.md).
    return text + 18 + 6 + 20 + 2 + 4;
  }
}

/// The `+N` trigger and its menu, as one forui [FPopoverMenu] — forui's own
/// menu surface and tile group, not a hand-rolled overlay column.
///
/// [FPopoverMenu] does not make its child tappable, so the trigger's press is
/// wired to the controller here (the same shape the desktop extension tile
/// uses for its right-click menu).
class _PinnedOverflow extends HookWidget {
  const _PinnedOverflow({
    required this.overflow,
    required this.activePackageName,
    required this.onSelect,
  });

  final List<ExtensionMeta> overflow;
  final String? activePackageName;
  final ValueChanged<ExtensionMeta> onSelect;

  @override
  Widget build(BuildContext context) {
    final controller = useFPopoverController();
    return FPopoverMenu.tiles(
      control: .managed(controller: controller),
      menu: [
        FTileGroup(
          children: [
            for (final meta in overflow)
              FTile(
                selected: meta.packageName == activePackageName,
                prefix: RailSourceIcon(meta: meta, size: 20),
                title: Text(
                  meta.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: SmallBadge(
                  label: searchExtensionTypeLabel(meta.type),
                ),
                onPress: () {
                  controller.hide();
                  onSelect(meta);
                },
              ),
          ],
        ),
      ],
      child: SearchPill(
        label: '+${overflow.length} more',
        selected: false,
        onTap: controller.toggle,
        minHeight: _kPillHeight,
        icon: FLucideIcons.chevronDown,
      ),
    );
  }
}

/// One pinned source pill: forui's [FButton]. The scoped state uses
/// `secondary` (a container fill) rather than `primary` — a near-white block
/// in a 28px strip out-shouts the results grid below it.
class _PinnedPill extends StatelessWidget {
  const _PinnedPill({
    required this.meta,
    required this.selected,
    required this.onTap,
  });

  final ExtensionMeta meta;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return FButton(
      variant: selected ? .secondary : .outline,
      size: .xs,
      mainAxisSize: .min,
      onPress: onTap,
      // A leading checkmark separates "this source is filtering the results"
      // from the sibling pills that are merely pinned.
      prefix: selected
          ? const Icon(FLucideIcons.check, size: 13)
          : RailSourceIcon(
              meta: meta,
              size: 18,
              radius: BorderRadius.circular(4),
            ),
      style: .delta(
        contentStyle: FButtonContentStyleDelta.delta(
          constraints: const BoxConstraints(minHeight: _kPillHeight),
          padding: const EdgeInsetsGeometryDelta.value(
            EdgeInsets.symmetric(horizontal: 10),
          ),
        ),
        decoration: FVariantsDelta.delta([
          FVariantOperation.all(
            DecorationDelta.shapeDelta(
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        ]),
      ),
      builder: (context, style, textStyle, iconStyle, progressStyle, child) =>
          Text(
            meta.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.theme.typography.body.md.copyWith(
              fontWeight: FontWeight.w500,
              color: textStyle.color,
            ),
          ),
    );
  }
}

/// The source's real icon with the mobile [TextCover] fallback — the same
/// tile the extension list tiles and the sidebar render.
class RailSourceIcon extends StatelessWidget {
  const RailSourceIcon({
    required this.meta,
    required this.size,
    this.radius,
    super.key,
  });

  final ExtensionMeta meta;
  final double size;
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) {
    final r = radius ?? BorderRadius.circular(6);
    final cover = TextCover(
      seed: meta.name,
      icon: searchContentTypeIcon(meta.type),
      size: size,
      borderRadius: r,
    );
    if (meta.icon == null || meta.icon!.isEmpty) {
      return SizedBox(width: size, height: size, child: cover);
    }
    return ClipRRect(
      borderRadius: r,
      child: ImageWidget(
        imageUrl: meta.icon,
        width: size,
        height: size,
        fit: BoxFit.cover,
        borderRadius: 0,
        errChild: cover,
      ),
    );
  }
}
