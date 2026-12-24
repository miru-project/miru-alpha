import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Every source in the history, searchable. Resolves to the pick (null
/// package = all sources), or null when dismissed.
Future<({String? package})?> showHistorySourceSheet(
  BuildContext context, {
  required Map<String, int> counts,
  required Map<String, ExtensionMeta> meta,
  required String? selected,
}) => showFSheet<({String? package})>(
  context: context,
  side: .btt,
  // Own height below; the default ratio would clip it over the keyboard.
  mainAxisMaxRatio: null,
  builder: (context) =>
      _HistorySourceSheet(counts: counts, meta: meta, selected: selected),
);

class _HistorySourceSheet extends HookWidget {
  const _HistorySourceSheet({
    required this.counts,
    required this.meta,
    required this.selected,
  });

  /// Most used first.
  final Map<String, int> counts;
  final Map<String, ExtensionMeta> meta;
  final String? selected;

  static const _rowHeight = 50.0;

  /// Grab bar, title, search and paddings around the list.
  static const _chrome = 200.0;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    final query = useValueListenable(controller).text.trim().toLowerCase();
    final colors = context.theme.colors;
    final media = MediaQuery.of(context);

    String nameOf(String package) => meta[package]?.name ?? package;
    final rows = <String?>[
      if (query.isEmpty) null,
      for (final package in counts.keys)
        if (nameOf(package).toLowerCase().contains(query)) package,
    ];
    // Sized by the full list, so typing never moves the field.
    final room =
        media.size.height -
        media.padding.vertical -
        media.viewInsets.bottom -
        _chrome;
    final height = math.max(
      _rowHeight * 2,
      math.min(
        media.textScaler.scale(_rowHeight) * (counts.length + 1),
        math.min(room, media.size.height * 0.55),
      ),
    );

    return HubSheetScaffold(
      title: 'download.filter_extension'.i18n.fill({
        'count': '${counts.length}',
      }),
      subtitle: null,
      onClose: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          searchField(
            controller: controller,
            hint: 'download.search_extensions'.i18n.fill({
              'count': '${counts.length}',
            }),
            onSubmit: (_) {},
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: height,
            child: rows.isEmpty
                ? Center(
                    child: Text(
                      'common.no_results'.i18n,
                      style: context.theme.typography.body.sm.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                  )
                : Align(
                    alignment: Alignment.topCenter,
                    child: FTileGroup.builder(
                      count: rows.length,
                      tileBuilder: (context, i) {
                        final package = rows[i];
                        final source = meta[package];
                        return FTile(
                          selected: package == selected,
                          prefix: source == null
                              ? Icon(
                                  package == null
                                      ? FLucideIcons.layers
                                      : FLucideIcons.blocks,
                                  size: 20,
                                )
                              : ExtensionIcon(meta: source),
                          title: Text(
                            package == null
                                ? 'download.all_extensions'.i18n
                                : nameOf(package),
                          ),
                          details: package == null
                              ? null
                              : Text('${counts[package]}'),
                          suffix: package == selected
                              ? const Icon(FLucideIcons.check, size: 18)
                              : null,
                          onPress: () =>
                              Navigator.of(context).pop((package: package)),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
