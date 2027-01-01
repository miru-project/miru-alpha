import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/extension.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/widget/small_badge.dart';
import 'package:miru_alpha/ui/features/extension/widget/text_cover.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Short media word for a card's type badge — the store card and the page's
/// type filter must name a type the same way.
String extensionTypeLabel(ExtensionType type) => switch (type) {
  ExtensionType.bangumi => 'media.video'.i18n,
  ExtensionType.manga => 'media.manga'.i18n,
  ExtensionType.fikushon => 'media.novel'.i18n,
  ExtensionType.all => 'common.all'.i18n,
};

/// Label tint of a media-type badge (video sky, manga emerald, novel purple);
/// 4.5:1 on the card in light and dark.
Color? extensionTypeAccent(ExtensionType type, Brightness brightness) {
  final dark = brightness == Brightness.dark;
  return switch (type) {
    ExtensionType.bangumi =>
      dark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1),
    ExtensionType.manga =>
      dark ? const Color(0xFF6EE7B7) : const Color(0xFF046C4E),
    ExtensionType.fikushon =>
      dark ? const Color(0xFFD8B4FE) : const Color(0xFF7E22CE),
    ExtensionType.all => null,
  };
}

IconData _extensionTypeGlyph(ExtensionType type) => switch (type) {
  ExtensionType.bangumi => FLucideIcons.clapperboard,
  ExtensionType.manga => FLucideIcons.bookOpen,
  ExtensionType.fikushon => FLucideIcons.scrollText,
  ExtensionType.all => FLucideIcons.puzzle,
};

String _versionLabel(String raw) => 'v${raw.replaceFirst(RegExp('^v'), '')}';

/// One extension store card (mock "Miru Alpha Extensions"): a row card —
/// icon, name row with type/NSFW/update-target badges, a code-font meta line
/// (`vX · LANG · by author · repo`), description, then the per-state action
/// set. Pure presentation — install state and callbacks are injected, so the
/// store page and the catalog's prototyping stories render the same widget
/// over different data.
class ExtensionStoreCard extends StatelessWidget {
  const ExtensionStoreCard({
    super.key,
    required this.data,
    required this.installed,
    required this.installedVersion,
    required this.needUpdate,
    this.repoLabel,
    this.onInstall,
    this.onUninstall,
    this.onOpenWebsite,
    this.onDetails,
    this.onSettings,
  });

  final DomainExtensionMeta data;
  final bool installed;
  final String installedVersion;
  final bool needUpdate;
  final VoidCallback? onInstall;
  final VoidCallback? onUninstall;

  /// Opens the extension's source website; when null the globe action is
  /// omitted entirely — the mock's action sets carry no website affordance,
  /// so only hosts that can serve one render it.
  final VoidCallback? onOpenWebsite;

  /// Surfaces the failed manifest's error dialog; null disables the action.
  final VoidCallback? onDetails;
  final VoidCallback? onSettings;

  /// Display name of the repository this entry came from, appended to the
  /// meta line (`· Official Repo`).
  final String? repoLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final broken = data.error?.isNotEmpty ?? false;

    final identityTile = SizedBox(
      width: 40,
      height: 40,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: data.icon == null || data.icon!.isEmpty
            ? TextCover(
                seed: data.name,
                icon: _extensionTypeGlyph(data.type),
                size: 40,
                borderRadius: BorderRadius.circular(10),
              )
            : ImageWidget(imageUrl: data.icon, fit: BoxFit.cover),
      ),
    );

    final nameRow = Row(
      // The badge label is 12px against a 16px title: centring their BOXES
      // leaves the label's baseline ~2px above the title's. Baseline
      // alignment puts both on one alphabetic baseline.
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        // The badge trails the name INLINE. Pushing it to the row's far end
        // (Expanded name + trailing badges) left ~468px of dead space
        // between a name and its own type badge, and the badge column
        // shifted 11px between cards whose action clusters differed in
        // width. Inline keeps the badge attached to the name it describes.
        Flexible(
          child: Text(
            data.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: typography.body.md.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
        const SizedBox(width: 6),
        SmallBadge(
          label: extensionTypeLabel(data.type),
          variant: .outline,
          labelColor: extensionTypeAccent(data.type, colors.brightness),
        ),
        if (data.nsfw) ...[
          const SizedBox(width: 4),
          SmallBadge(label: 'extension.nsfw'.i18n, variant: .destructive),
        ],
        // The update chip names the TARGET version; the meta line carries the
        // installed one — the pair reads as "current → offered" without a
        // delta sentence.
        if (needUpdate) ...[
          const SizedBox(width: 4),
          SmallBadge(label: _versionLabel(data.version), variant: .secondary),
        ],
      ],
    );

    final metaLine = Text(
      [
        _versionLabel(installed ? installedVersion : data.version),
        data.lang.toUpperCase(),
        if (data.author.isNotEmpty) 'by ${data.author}',
        if (repoLabel != null && repoLabel!.isNotEmpty) repoLabel!,
      ].join(' · '),
      style: typography.body.sm.copyWith(
        color: colors.mutedForeground,
        // fontFamily: 'RobotoMono',
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    final hasDescription = data.description?.isNotEmpty ?? false;
    final description = Text(
      broken
          ? data.error!
          : hasDescription
          ? data.description!
          : _bodyFallback(data),
      style: typography.body.sm.copyWith(
        color: broken ? colors.destructive : colors.mutedForeground,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(12),
        // A failed manifest gets its own edge colour so the error reads
        // before the card is even opened.
        border: Border.all(color: broken ? colors.destructive : colors.border),
      ),
      child: Row(
        children: [
          identityTile,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 4,
              children: [nameRow, metaLine, description],
            ),
          ),
          const SizedBox(width: 12),
          _actions(context, broken: broken),
        ],
      ),
    );
  }

  /// The per-state action set (mock `buildActions`): a failed manifest gets
  /// an inspect affordance; installed cards get settings (+ the website when
  /// one exists) and uninstall; an update or an available entry gets its
  /// single install-shaped primary action.
  Widget _actions(BuildContext context, {required bool broken}) {
    final colors = context.theme.colors;
    final children = <Widget>[];
    if (broken) {
      // A labeled recovery affordance, not a passive exclamation mark: the
      // dialog it opens is the card's path to the error log (round-4 review).
      children.add(
        FButton(
          variant: .outline,
          size: .sm,
          mainAxisSize: .min,
          onPress: onDetails,
          prefix: Icon(
            FLucideIcons.circleAlert,
            size: 14,
            color: colors.destructive,
          ),
          child: Text('common.details.details'.i18n),
        ),
      );
    }
    if (installed && !broken) {
      if (onOpenWebsite != null) {
        children.add(
          FButton.icon(
            variant: .ghost,
            size: .sm,
            onPress: onOpenWebsite,
            semanticsLabel: 'common.open_website'.i18n,
            child: Icon(
              FLucideIcons.globe,
              size: 15,
              color: colors.mutedForeground,
            ),
          ),
        );
      }
      children.add(
        FButton.icon(
          variant: .ghost,
          size: .sm,
          onPress: onSettings,
          semanticsLabel: 'common.settings'.i18n,
          child: Icon(
            FLucideIcons.settings,
            size: 15,
            color: colors.mutedForeground,
          ),
        ),
      );
    }
    // A hairline between content actions and the destructive one keeps
    // mis-clicks off the uninstall affordance.
    if (children.isNotEmpty) {
      children
        ..add(const SizedBox(width: 4))
        ..add(Container(width: 1, height: 16, color: colors.border))
        ..add(const SizedBox(width: 4));
    }
    children.add(
      FButton.icon(
        variant: .ghost,
        size: .sm,
        onPress: onUninstall,
        semanticsLabel: 'extension.uninstall'.i18n,
        child: Icon(
          FLucideIcons.trash2,
          size: 15,
          color: installed || broken
              ? colors.mutedForeground
              : colors.mutedForeground.withValues(alpha: 0.55),
        ),
      ),
    );
    if (!installed && !broken) {
      children.add(
        FButton(
          variant: .outline,
          size: .sm,
          mainAxisSize: .min,
          onPress: onInstall,
          prefix: const Icon(FLucideIcons.download, size: 14),
          child: Text('common.install'.i18n),
        ),
      );
    } else if (needUpdate) {
      children.add(
        FButton(
          // Update carries the primary fill: on a management page the
          // frequent tasks are update/configure, not install.
          variant: .primary,
          size: .sm,
          mainAxisSize: .min,
          onPress: onInstall,
          prefix: const Icon(FLucideIcons.circleFadingArrowUp, size: 14),
          child: Text('common.update'.i18n),
        ),
      );
    }
    return Row(mainAxisSize: MainAxisSize.min, spacing: 4, children: children);
  }
}

/// The body line for a card without a description: the first real field on
/// the manifest — tags, then the website host, then the package id. Every
/// card renders something, so no row reads as a dead gap.
String _bodyFallback(DomainExtensionMeta d) {
  final tags = d.tags.whereType<String>().toList();
  if (tags.isNotEmpty) return tags.map((t) => '#$t').join('  ');
  final host = d.webSite.replaceFirst(RegExp(r'^https?://'), '');
  if (host.isNotEmpty) return host;
  return d.packageName;
}
