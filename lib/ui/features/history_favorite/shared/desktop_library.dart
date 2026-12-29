/// What the desktop Favorites and History pages share: title row, filter
/// status, zero state, cover parts. The tiles stay each page's own.
library;

import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// "12 titles" / "1 title".
String titleCountLabel(int n) => n == 1
    ? 'favorite.count_one'.i18n
    : 'favorite.count'.i18n.replaceAll('{count}', '$n');

/// Title + total. The media type is the top bar's.
class DesktopLibraryHeader extends StatelessWidget {
  const DesktopLibraryHeader({super.key, required this.title, this.count});

  final String title;

  /// "12 titles"; null hides it.
  final String? count;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Row(
      children: [
        Flexible(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 28),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              count ?? '',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.typography.body.sm.copyWith(
                color: t.colors.mutedForeground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// "5 of 12 titles · Clear filters" while anything narrows the grid.
class DesktopFilterStatus extends StatelessWidget {
  const DesktopFilterStatus({
    super.key,
    required this.shown,
    required this.total,
    required this.onClear,
  });

  final int shown;

  /// "12 titles".
  final String total;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'favorite.showing'.i18n
              .replaceAll('{shown}', '$shown')
              .replaceAll('{total}', total),
          style: t.typography.body.sm.copyWith(
            color: t.colors.mutedForeground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 8),
        FButton(
          variant: .ghost,
          size: .xs,
          mainAxisSize: .min,
          prefix: const Icon(FLucideIcons.x),
          onPress: onClear,
          child: Text('favorite.clear_filters'.i18n),
        ),
      ],
    );
  }
}

/// Zero state: icon, what's missing, one next step.
class DesktopLibraryEmpty extends StatelessWidget {
  const DesktopLibraryEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 80),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: t.colors.muted,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: t.colors.mutedForeground),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: t.typography.body.lg.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Text(
                body,
                textAlign: TextAlign.center,
                style: t.typography.body.sm.copyWith(
                  color: t.colors.mutedForeground,
                ),
              ),
            ),
            const SizedBox(height: 20),
            FButton(
              size: .sm,
              mainAxisSize: .min,
              onPress: onAction,
              child: Text(action),
            ),
          ],
        ),
      ),
    );
  }
}

/// Designed stand-in for a missing cover: type glyph and title, centred
/// (the corners stay free for the badges and the actions button).
class DesktopNoCover extends StatelessWidget {
  const DesktopNoCover({super.key, required this.title, required this.type});

  final String title;
  final ExtensionType type;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [t.colors.secondary, t.colors.muted],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 10,
          children: [
            Icon(
              extensionTypeIcon(type),
              size: 28,
              color: t.colors.mutedForeground,
            ),
            Text(
              title,
              maxLines: 3,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: t.typography.body.xs.copyWith(
                color: t.colors.mutedForeground,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Source icon + name; says so when the source is gone (can't open).
class DesktopSourceLine extends StatelessWidget {
  const DesktopSourceLine({super.key, required this.meta});

  final ExtensionMeta? meta;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final style = t.typography.body.xs.copyWith(
      color: meta == null ? t.colors.destructive : t.colors.mutedForeground,
    );
    return Row(
      spacing: 6,
      children: [
        if (meta case final m?)
          ExtensionIcon(meta: m, size: 14)
        else
          Icon(FLucideIcons.circleAlert, size: 13, color: style.color),
        Expanded(
          child: Text(
            meta?.name ?? 'favorite.source_missing'.i18n,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }
}

/// 28px "⋯" over the cover; dark so it reads on any art.
class DesktopCoverMenuButton extends StatelessWidget {
  const DesktopCoverMenuButton({super.key, required this.onPress});

  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    return FTooltip(
      tipBuilder: (_, _) => Text('favorite.more_actions'.i18n),
      child: FTappable(
        onPress: onPress,
        semanticsLabel: 'favorite.more_actions'.i18n,
        builder: (context, states, _) => Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: Colors.black.withValues(
              alpha: states.contains(FTappableVariant.hovered) ? 0.85 : 0.66,
            ),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            FLucideIcons.ellipsis,
            size: 16,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
