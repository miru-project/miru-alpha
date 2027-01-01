import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/ui/core/widget/small_badge.dart';
import 'package:miru_alpha/ui/features/extension/widget/text_cover.dart';
import 'package:miru_alpha/ui/features/search/widget/directory_source_card.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// One computed directory row: the page derives visibility from its provider
/// state once and hands the row everything it renders.
class SourceDirectoryRowData {
  const SourceDirectoryRowData({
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

  /// Opens this extension's own latest page. The row's identity cell is the
  /// tap target; pin/hide stay separate controls.
  final VoidCallback? onOpen;
  final VoidCallback? onTogglePin;
  final VoidCallback? onToggleHide;
}

/// The search directory's list mode (mock "Miru Alpha Search — Entry &
/// Sources" table): ONE bordered table per section — Extension / Media /
/// Lang / Visibility / Action header, then full-width rows. Fixed-width
/// utility slots (badge/button columns) never squeeze; shrinking the window
/// compresses only the Extension column.
class SourceDirectoryTable extends StatelessWidget {
  const SourceDirectoryTable({super.key, required this.rows});

  final List<SourceDirectoryRowData> rows;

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
                _cell(headerLabel('extension.name'.i18n), flex: 5),
                _fixedCell(
                  headerLabel('search.media_label'.i18n),
                  width: 90,
                  alignment: Alignment.center,
                ),
                _fixedCell(headerLabel('extension.lang'.i18n), width: 64),
                _fixedCell(
                  Align(
                    alignment: Alignment.centerRight,
                    child: headerLabel('common.actions'.i18n),
                  ),
                  width: 96,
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
  /// shrinking the window compresses only the flexible text columns. The
  /// horizontal padding is the column gutter — without it adjacent fixed
  /// cells butt against each other (LANG ran straight into ACTIONS).
  Widget _fixedCell(
    Widget child, {
    required double width,
    Alignment alignment = Alignment.centerLeft,
  }) => Align(
    alignment: alignment,
    child: SizedBox(
      width: width,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Align(alignment: alignment, child: child),
      ),
    ),
  );

  Widget _row(BuildContext context, SourceDirectoryRowData row) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final meta = row.meta;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: Row(
        children: [
          _cell(
            FTappable(
              onPress: row.onOpen,
              semanticsLabel: meta.name,
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 32,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: TextCover(
                        seed: meta.name,
                        icon: searchContentTypeIcon(meta.type),
                        size: 32,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          meta.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.md.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          meta.description ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: typography.body.sm.copyWith(
                            color: colors.mutedForeground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            flex: 5,
          ),
          _fixedCell(
            SmallBadge(
              label: directorySourceTypeLabel(meta.type),
              variant: .outline,
              labelColor: directorySourceTypeAccent(
                meta.type,
                colors.brightness,
              ),
            ),
            width: 90,
            alignment: Alignment.center,
          ),
          _fixedCell(
            Text(
              meta.lang.toUpperCase(),
              style: typography.body.sm.copyWith(
                fontFamily: 'RobotoMono',
                color: colors.mutedForeground,
              ),
            ),
            width: 64,
          ),
          _fixedCell(
            Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                // The pin icon IS the visibility state — a separate badge
                // repeating it was redundant.
                FButton.icon(
                  variant: .ghost,
                  size: .xs,
                  onPress: row.onTogglePin,
                  semanticsLabel: row.pinned
                      ? 'extension.unpin'.i18n
                      : 'extension.pin'.i18n,
                  child: Icon(
                    row.pinned ? FLucideIcons.pin : FLucideIcons.pinOff,
                    size: 14,
                    color: row.pinned
                        ? colors.foreground
                        : colors.mutedForeground,
                  ),
                ),
                FButton.icon(
                  variant: .ghost,
                  size: .xs,
                  onPress: row.onToggleHide,
                  semanticsLabel: row.hidden
                      ? 'extension.unhide'.i18n
                      : 'extension.hide'.i18n,
                  child: Icon(
                    row.hidden ? FLucideIcons.eye : FLucideIcons.eyeOff,
                    size: 14,
                    color: row.hidden
                        ? colors.foreground
                        : colors.mutedForeground,
                  ),
                ),
              ],
            ),
            width: 96,
            alignment: Alignment.centerRight,
          ),
        ],
      ),
    );
  }
}
