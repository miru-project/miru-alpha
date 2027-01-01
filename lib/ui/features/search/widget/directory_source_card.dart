import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/extension/widget/text_cover.dart';
import 'package:miru_alpha/ui/core/widget/small_badge.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/domain/models/extension.dart' as domain;
import 'package:miru_alpha/ui/features/extension/widget/extension_store_card.dart'
    show extensionTypeAccent;

/// Short media word for a source card's type badge.
String directorySourceTypeLabel(ExtensionType type) => switch (type) {
  ExtensionType.bangumi => 'media.video'.i18n,
  ExtensionType.manga => 'media.manga'.i18n,
  ExtensionType.fikushon => 'media.novel'.i18n,
  ExtensionType.all => 'common.all'.i18n,
};

/// [extensionTypeAccent] for the search model's own type enum.
Color? directorySourceTypeAccent(ExtensionType type, Brightness brightness) =>
    extensionTypeAccent(
      domain.ExtensionType.values.byName(type.name),
      brightness,
    );

/// The search directory's source card (mock 3-row anatomy): monogram + name +
/// type + visibility badge, then `vX · LANG`, then a 1-line description, with
/// pin/hide actions. Own widget (not the shared [DesktopSearchListTile]) so
/// the directory gets the mock's metadata density without touching siblings.
/// Pin/hide state is injected; the owner persists the toggle.
///
/// Hover feedback is a SURFACE response — background tint, border lift, name
/// brightening — with the animated scale kept to the 40px icon. A card here is
/// ~780x90 (nearly 9:1), so scaling it would expand ~23px sideways against
/// ~3px vertically: the row reads as stretching into its gutter rather than
/// lifting, and twenty of them under one cursor sweep flicker. The scale also
/// only ever moves the icon, never the pin/hide buttons, so a target the user
/// is already aiming at cannot slide out from under the pointer.
class DirectorySourceCard extends StatefulWidget {
  const DirectorySourceCard({
    super.key,
    required this.meta,
    required this.pinned,
    required this.hidden,
    this.onOpen,
    this.onTogglePin,
    this.onToggleHide,
  });

  final ExtensionMeta meta;
  final bool pinned;
  final bool hidden;

  /// Opens this extension's own latest page. The card body is the tap target;
  /// pin/hide stay separate controls so tapping them never navigates.
  final VoidCallback? onOpen;
  final VoidCallback? onTogglePin;
  final VoidCallback? onToggleHide;

  @override
  State<DirectorySourceCard> createState() => _DirectorySourceCardState();
}

class _DirectorySourceCardState extends State<DirectorySourceCard> {
  bool _hovered = false;

  static const _duration = Duration(milliseconds: 140);

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final meta = widget.meta;

    // FTappable's own region is opaque, so hover is read from its hook rather
    // than from a MouseRegion wrapper (a wrapper loses the state the moment
    // the pointer reaches the inner controls).
    final body = FTappable(
      onPress: widget.onOpen,
      onHoverChange: _setHovered,
      semanticsLabel: meta.name,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            // The only thing that scales: a 40px tile has room to grow without
            // disturbing the row's geometry.
            AnimatedScale(
              scale: _hovered ? 1.06 : 1,
              duration: _duration,
              curve: Curves.easeOut,
              child: SizedBox(
                width: 40,
                height: 40,
                child: _DirIcon(meta: meta),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    // The badge label is 12px against a 16px title: centring
                    // their BOXES leaves the label's baseline ~2px above the
                    // title's. Baseline alignment puts both on one alphabetic
                    // baseline.
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      // The badge trails the name INLINE. Pushing it to the
                      // row's far end (Expanded name + trailing badge) left
                      // ~450px of dead space between a name and its own type
                      // badge. Inline keeps the badge attached to the name it
                      // describes.
                      Flexible(
                        child: Text(
                          meta.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.md.copyWith(
                            fontWeight: FontWeight.w600,
                            // Resting title is the card's own foreground; the
                            // hover step is a full-white lift on top of it.
                            color: _hovered
                                ? colors.foreground
                                : colors.foreground.withValues(alpha: 0.86),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SmallBadge(
                        label: directorySourceTypeLabel(meta.type),
                        variant: .outline,
                        labelColor: directorySourceTypeAccent(
                          meta.type,
                          colors.brightness,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (meta.version.isNotEmpty)
                        searchVersionLabel(meta.version),
                      meta.lang.toUpperCase(),
                      if (meta.author.isNotEmpty) 'by ${meta.author}',
                    ].join(' · '),
                    style: typography.body.sm.copyWith(
                      color: colors.mutedForeground,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meta.description ?? '',
                    style: typography.body.sm.copyWith(
                      color: colors.mutedForeground,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return AnimatedContainer(
      duration: _duration,
      curve: Curves.easeOut,
      // Background tint + border lift, not a transform: nothing moves, so the
      // grid tracks stay intact and the text never re-rasterises mid-hover.
      decoration: BoxDecoration(
        color: _hovered ? colors.muted.withAlpha(70) : Colors.transparent,
        borderRadius: context.theme.style.borderRadius.md,
      ),
      child: MiruCard(
        style: FCardStyleDelta.delta(
          decoration: .boxDelta(
            border: .all(
              color: _hovered
                  ? colors.foreground.withValues(alpha: 0.28)
                  : colors.border,
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            // The open target is the whole card EXCEPT the actions: FTappable
            // carries forui's hover/focus/press states, which GestureDetector
            // does not, and keeping it off the action buttons means a pin tap
            // never also navigates.
            Expanded(child: body),
            // Static on purpose: these are click targets, and a hover scale
            // that moved them would make the pointer chase its own button.
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _DirAction(
                    icon: widget.pinned
                        ? FLucideIcons.pin
                        : FLucideIcons.pinOff,
                    active: widget.pinned,
                    onPress: widget.onTogglePin,
                  ),
                  const SizedBox(width: 6),
                  _DirAction(
                    icon: widget.hidden
                        ? FLucideIcons.eye
                        : FLucideIcons.eyeOff,
                    active: widget.hidden,
                    onPress: widget.onToggleHide,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A 32px card action. Resting glyphs are de-emphasised so ten rows of icon
/// buttons do not out-shout the content they act on.
class _DirAction extends StatelessWidget {
  const _DirAction({
    required this.icon,
    required this.active,
    required this.onPress,
  });

  final IconData icon;
  final bool active;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FButton.icon(
      variant: .outline,
      size: .xs,
      style: .delta(
        contentStyle: FButtonContentStyleDelta.delta(
          constraints: const BoxConstraints(minHeight: 32, minWidth: 32),
          padding: const EdgeInsetsGeometryDelta.value(
            EdgeInsets.symmetric(horizontal: 6),
          ),
        ),
      ),
      onPress: onPress,
      child: Icon(
        icon,
        size: 15,
        color: active ? colors.foreground : colors.mutedForeground,
      ),
    );
  }
}

class _DirIcon extends StatelessWidget {
  const _DirIcon({required this.meta});

  final ExtensionMeta meta;

  @override
  Widget build(BuildContext context) {
    // The app's tonal identity tile (hue derived from the name, category
    // glyph centred) — the same fallback the mobile list tile renders, so a
    // missing icon still gives the source a recognisable face.
    final fallback = TextCover(
      seed: meta.name,
      icon: searchContentTypeIcon(meta.type),
      size: 40,
      borderRadius: BorderRadius.circular(10),
    );
    if (meta.icon == null || meta.icon!.isEmpty) {
      return fallback;
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ImageWidget(
        imageUrl: meta.icon,
        width: 40,
        height: 40,
        fit: BoxFit.cover,
        borderRadius: 0,
        errChild: fallback,
      ),
    );
  }
}
