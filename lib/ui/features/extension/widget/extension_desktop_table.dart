import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/domain/models/extension.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/widget/small_badge.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_store_card.dart';
import 'package:miru_alpha/ui/features/extension/widget/text_cover.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// One computed store row: the page derives install state from its providers
/// once and hands the row everything it renders.
class ExtensionStoreRowData {
  const ExtensionStoreRowData({
    required this.data,
    required this.repoUrl,
    required this.repoLabel,
    required this.installed,
    required this.installedVersion,
    required this.needUpdate,
    this.onInstall,
    this.onUninstall,
    this.onOpenWebsite,
    this.onDetails,
    this.onSettings,
  });

  final DomainExtensionMeta data;
  final String repoUrl;
  final String? repoLabel;
  final bool installed;
  final String installedVersion;
  final bool needUpdate;
  final VoidCallback? onInstall;
  final VoidCallback? onUninstall;
  final VoidCallback? onOpenWebsite;
  final VoidCallback? onDetails;
  final VoidCallback? onSettings;
}

/// The extensions page's list mode (mock "Miru Alpha Extensions — Table
/// Layout"): ONE bordered table — Extension / Type / Version / Lang / Author
/// / Action header, then full-width rows. The [ExtensionStoreCard] stays the
/// grid mode; the two share every token via the same row data.
class ExtensionDesktopTable extends StatelessWidget {
  const ExtensionDesktopTable({super.key, required this.rows});

  final List<ExtensionStoreRowData> rows;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    Widget headerLabel(String text) => Text(
      text.toUpperCase(),
      style: typography.body.sm.copyWith(
        fontWeight: FontWeight.w500,
        letterSpacing: 0.6,
        color: colors.mutedForeground,
      ),
    );

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: colors.muted.withAlpha(77),
            child: Row(
              children: [
                _cell(headerLabel('extension.name'.i18n), flex: 4),
                _fixedCell(
                  headerLabel('common.type'.i18n),
                  width: 84,
                  alignment: Alignment.center,
                ),
                _fixedCell(headerLabel('search.sort_version'.i18n), width: 72),
                _fixedCell(headerLabel('extension.lang'.i18n), width: 64),
                _cell(headerLabel('extension.author'.i18n), flex: 2),
                _fixedCell(
                  Align(
                    alignment: Alignment.centerRight,
                    child: headerLabel('common.actions'.i18n),
                  ),
                  width: 240,
                ),
              ],
            ),
          ),
          for (final row in rows) _row(context, row),
        ],
      ),
    );
  }

  Widget _cell(
    Widget child, {
    int flex = 1,
    Alignment alignment = Alignment.centerLeft,
  }) => Expanded(
    flex: flex,
    child: Align(alignment: alignment, child: child),
  );

  /// Fixed-width utility slot: badges and buttons never squeeze, so
  /// shrinking the window compresses only the flexible text columns.
  Widget _fixedCell(
    Widget child, {
    required double width,
    Alignment alignment = Alignment.centerLeft,
  }) => Align(
    alignment: alignment,
    child: SizedBox(width: width, child: child),
  );

  Widget _row(BuildContext context, ExtensionStoreRowData row) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final data = row.data;
    final broken = data.error?.isNotEmpty ?? false;
    final actions = <Widget>[];
    if (broken) {
      actions.add(
        FButton(
          variant: .outline,
          size: .xs,
          mainAxisSize: .min,
          onPress: row.onDetails,
          prefix: Icon(
            FLucideIcons.circleAlert,
            size: 13,
            color: colors.destructive,
          ),
          child: Text('common.details.details'.i18n),
        ),
      );
    }
    if (row.installed && !broken) {
      if (row.onOpenWebsite != null) {
        actions.add(
          FButton.icon(
            variant: .ghost,
            size: .xs,
            onPress: row.onOpenWebsite,
            semanticsLabel: 'common.open_website'.i18n,
            child: Icon(
              FLucideIcons.globe,
              size: 14,
              color: colors.mutedForeground,
            ),
          ),
        );
      }
      actions.add(
        FButton.icon(
          variant: .ghost,
          size: .xs,
          onPress: row.onSettings,
          semanticsLabel: 'common.settings'.i18n,
          child: Icon(
            FLucideIcons.settings,
            size: 14,
            color: colors.mutedForeground,
          ),
        ),
      );
    }
    if (actions.isNotEmpty) {
      actions
        ..add(const SizedBox(width: 4))
        ..add(Container(width: 1, height: 16, color: colors.border))
        ..add(const SizedBox(width: 4));
    }
    actions.add(
      FButton.icon(
        variant: .ghost,
        size: .xs,
        onPress: row.onUninstall,
        semanticsLabel: 'extension.uninstall'.i18n,
        child: Icon(
          FLucideIcons.trash2,
          size: 14,
          color: row.installed || broken
              ? colors.mutedForeground
              : colors.mutedForeground.withValues(alpha: 0.55),
        ),
      ),
    );
    if (!row.installed && !broken) {
      actions.add(
        FButton(
          variant: .outline,
          size: .xs,
          mainAxisSize: .min,
          onPress: row.onInstall,
          prefix: const Icon(FLucideIcons.download, size: 13),
          child: Text('common.install'.i18n),
        ),
      );
    } else if (row.needUpdate) {
      actions.add(
        FButton(
          variant: .primary,
          size: .xs,
          mainAxisSize: .min,
          onPress: row.onInstall,
          prefix: const Icon(FLucideIcons.circleFadingArrowUp, size: 13),
          child: Text('common.update'.i18n),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: broken ? colors.destructive.withAlpha(20) : null,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          _cell(
            Row(
              children: [
                SizedBox.square(
                  dimension: 32,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: data.icon == null || data.icon!.isEmpty
                        ? TextCover(
                            seed: data.name,
                            icon: _glyph(data.type),
                            size: 32,
                            borderRadius: BorderRadius.circular(8),
                          )
                        : ImageWidget(imageUrl: data.icon, fit: BoxFit.cover),
                  ),
                ),
                const SizedBox(width: 12),
                // Expanded, not a bare non-flex child: a shrink-wrap Row
                // hands its children unbounded width, which crashes the
                // Flexible name below.
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          // The chip trails at the END of the line instead
                          // of stacking in the title's direction.
                          Expanded(
                            child: Text(
                              data.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: typography.body.md.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          if (row.needUpdate) ...[
                            const SizedBox(width: 4),
                            SmallBadge(
                              label:
                                  'v${data.version.replaceFirst(RegExp('^v'), '')}',
                              variant: .secondary,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        broken ? data.error! : (data.description ?? ''),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.body.sm.copyWith(
                          // Light theme: the pale red fill needs a deep red
                          // for 4.5:1+ (the mock's on-error-container token);
                          // dark keeps the theme's own destructive.
                          color: broken
                              ? (colors.brightness == Brightness.light
                                    ? const Color(0xFF93000A)
                                    : colors.destructive)
                              : colors.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            flex: 4,
          ),
          _fixedCell(
            SmallBadge(
              label: extensionTypeLabel(data.type),
              variant: .outline,
              labelColor: extensionTypeAccent(data.type, colors.brightness),
            ),
            width: 84,
            alignment: Alignment.center,
          ),
          _fixedCell(
            Text(
              'v${(row.installed ? row.installedVersion : data.version).replaceFirst(RegExp('^v'), '')}',
              style: typography.body.sm.copyWith(
                fontFamily: 'RobotoMono',
                color: colors.mutedForeground,
              ),
            ),
            width: 72,
          ),
          _fixedCell(
            Text(
              data.lang.toUpperCase(),
              style: typography.body.sm.copyWith(
                fontFamily: 'RobotoMono',
                color: colors.mutedForeground,
              ),
            ),
            width: 64,
          ),
          _cell(
            Text(
              data.author,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: typography.body.sm.copyWith(color: colors.mutedForeground),
            ),
            flex: 2,
          ),
          _fixedCell(
            Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: actions),
            width: 240,
            alignment: Alignment.centerRight,
          ),
        ],
      ),
    );
  }
}

IconData _glyph(ExtensionType type) => switch (type) {
  ExtensionType.bangumi => FLucideIcons.clapperboard,
  ExtensionType.manga => FLucideIcons.bookOpen,
  ExtensionType.fikushon => FLucideIcons.scrollText,
  ExtensionType.all => FLucideIcons.puzzle,
};
