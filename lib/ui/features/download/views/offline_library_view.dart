import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/downloads_spacing.dart';
import 'package:miru_alpha/ui/features/download/widget/download_library_row.dart';
import 'package:miru_alpha/ui/features/download/widget/download_media_chips.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart'
    show HubSheetScaffold;
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

/// Sort orders the offline library cycles through.
enum LibrarySort {
  newest,
  az,
  size;

  String get label => switch (this) {
    LibrarySort.newest => 'download.sort_newest'.i18n,
    LibrarySort.az => 'download.sort_az'.i18n,
    LibrarySort.size => 'download.sort_size'.i18n,
  };
}

/// Everything saved on disk, filterable by media type and extension, with a
/// searchable extension picker that scales past 30 sources.
///
/// Pure presentation: filtering, sorting and the sheet are local; opening an
/// entry leaves through [onOpenEntry].
class OfflineLibraryView extends HookConsumerWidget {
  const OfflineLibraryView({
    super.key,
    required this.entries,
    required this.onOpenEntry,
    this.initialFilter = DownloadMediaFilter.all,
    this.initialExtFilter,
    this.initialSort = LibrarySort.newest,
  });

  final List<DownloadLibraryEntry> entries;
  final ValueChanged<DownloadLibraryEntry> onOpenEntry;

  /// Entry state, so a deep link (or a catalog story) can open pre-filtered.
  final DownloadMediaFilter initialFilter;
  final String? initialExtFilter;
  final LibrarySort initialSort;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = useState(initialFilter);
    final extFilter = useState<String?>(initialExtFilter);
    final query = useState('');
    final sort = useState(initialSort);

    final availableExts = <String, int>{};
    for (final entry in entries) {
      if (filter.value != DownloadMediaFilter.all &&
          DownloadMediaFilter.fromCategory(entry.category) != filter.value) {
        continue;
      }
      availableExts[entry.extLabel] = (availableExts[entry.extLabel] ?? 0) + 1;
    }
    if (extFilter.value != null &&
        !availableExts.containsKey(extFilter.value)) {
      extFilter.value = null;
    }

    final q = query.value.trim().toLowerCase();
    var visible = entries.where((entry) {
      final filterOk =
          filter.value == DownloadMediaFilter.all ||
          DownloadMediaFilter.fromCategory(entry.category) == filter.value;
      final extOk =
          extFilter.value == null || entry.extLabel == extFilter.value;
      final queryOk =
          q.isEmpty ||
          entry.title.toLowerCase().contains(q) ||
          entry.extLabel.toLowerCase().contains(q) ||
          entry.formatLabel.toLowerCase().contains(q);
      return filterOk && extOk && queryOk;
    }).toList();
    switch (sort.value) {
      case LibrarySort.az:
        visible.sort((a, b) => a.title.compareTo(b.title));
      case LibrarySort.size:
        visible.sort((a, b) => b.sizeBytes.compareTo(a.sizeBytes));
      case LibrarySort.newest:
        break;
    }

    return MiruScaffold.mobile(
      contentWidth: kDownloadPageWidth,
      childPad: false,
      sliverHeaders: [
        StaticSliverHeaderDelegate(
          maxExtent: 56,
          minExtent: 56,
          child: DownloadsScreenHeader(
            title: 'download.offline_library'.i18n,
            // The header count follows the same filtered list the rows come from, so a
            // filter can never make it contradict the summary strip.
            // The title bar holds the title, its count and ONE compact
            // action: the sort order (the design's "⇅ Newest"). It is about
            // the whole list, so it sits with the title; the extension
            // FILTER lives on the summary row next to what it filters.
            trailing: FButton(
              variant: .outline,
              mainAxisSize: .min,
              prefix: const Icon(FLucideIcons.arrowUpDown),
              onPress: () => sort.value = LibrarySort
                  .values[(sort.value.index + 1) % LibrarySort.values.length],
              child: Text(sort.value.label),
            ),
          ),
        ),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              kDownloadPageGutter,
              8,
              kDownloadPageGutter,
              0,
            ),
            // The search field spans the FULL row. The extension filter
            // moved up into the title bar's trailing slot, so nothing
            // shares this row and the field matches the one on the
            // Favorites tab and on the queue screen.
            child: _LibrarySearchField(
              onChanged: (value) => query.value = value,
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              kDownloadPageGutter,
              8,
              kDownloadPageGutter,
              0,
            ),
            // The app's shared chip rail — the Favorites tab's own shape:
            // scrolling pills. The SORT control used to sit at this row's
            // right end, but a sort selector is not a filter chip: putting
            // it in the scrolling rail made it read as a fifth media
            // filter and it collided with the pills on a 330px screen.
            // It has its own summary bar below.
            child: AppChipRail(
              children: [
                for (final facet in DownloadMediaFilter.values)
                  AppFilterPill(
                    label: DownloadMediaChips.labelFor(facet),
                    selected: filter.value == facet,
                    onTap: () => filter.value = facet,
                  ),
                // The extension filter is a filter too, so it lives in the
                // filter rail: a dropdown pill (chevron) that opens the
                // searchable picker, selected while a source is picked.
                AppFilterPill(
                  label: extFilter.value ?? 'download.all_extensions'.i18n,
                  selected: extFilter.value != null,
                  icon: FLucideIcons.chevronDown,
                  onTap: () async {
                    final picked = await _showExtensionPicker(
                      context,
                      available: availableExts,
                      current: extFilter.value,
                    );
                    // Null = the sheet was dismissed (X, scrim, back):
                    // keep the current filter. A pick is wrapped so that
                    // choosing "All extensions" (ext: null) still counts.
                    if (picked != null) extFilter.value = picked.ext;
                  },
                ),
              ],
            ),
          ),
        ),
        // A list caption, not a control row: what the filtered list holds.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              kDownloadPageGutter,
              16,
              kDownloadPageGutter,
              0,
            ),
            child: Text(
              'download.library_summary'.i18n.fill({
                'count': '${visible.length}',
                'size': formatBytes(_totalBytes(visible)),
              }),
              style: context.theme.typography.body.xs.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              kDownloadPageGutter,
              8,
              kDownloadPageGutter,
              0,
            ),
            child: visible.isEmpty
                ? _EmptyLibrary(
                    onReset: () {
                      filter.value = DownloadMediaFilter.all;
                      extFilter.value = null;
                      query.value = '';
                    },
                  )
                : MiruTileGroup(
                    // The tile group's hairline separates the rows (the
                    // hub's list card draws its dividers the same way), so
                    // the library reads as one surface.
                    children: [
                      for (final entry in visible)
                        DownloadLibraryRow(
                          entry: entry,
                          onTap: () => onOpenEntry(entry),
                        ),
                    ],
                  ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}

/// The on-disk total of the listed series.
///
/// The library's summary line says how much the visible list holds, which
/// is the number the user actually cares about ("3 series · 1.8 GB saved")
/// rather than the header's bare count.
int _totalBytes(List<DownloadLibraryEntry> entries) {
  return entries.fold<int>(0, (sum, entry) => sum + entry.sizeBytes);
}

Future<({String? ext})?> _showExtensionPicker(
  BuildContext context, {
  required Map<String, int> available,
  required String? current,
}) {
  return showFSheet<({String? ext})>(
    context: context,
    // A BOTTOM sheet's ratio must cap the HEIGHT only (the same constraint
    // the hub's sheets apply), so the picker stays full-bleed on desktop.
    constraints: const BoxConstraints(maxWidth: double.infinity),
    side: .btt,
    builder: (context) =>
        _ExtensionPickerSheet(available: available, current: current),
  );
}

class _ExtensionPickerSheet extends HookWidget {
  const _ExtensionPickerSheet({required this.available, required this.current});

  final Map<String, int> available;
  final String? current;

  @override
  Widget build(BuildContext context) {
    final query = useState('');
    final colors = context.theme.colors;
    final q = query.value.trim().toLowerCase();
    final rows = <({String? ext, int count})>[
      (ext: null, count: available.values.fold(0, (sum, c) => sum + c)),
      for (final entry in available.entries)
        (ext: entry.key, count: entry.value),
    ]..sort((a, b) => b.count.compareTo(a.count));
    final visible = rows
        .where((r) => q.isEmpty || (r.ext ?? '').toLowerCase().contains(q))
        .toList();

    // The hub's sheet chrome (grab bar, title row, close button) and the
    // app's tile-group row list — the same pair every other download
    // sheet draws from, so the picker reads as one of them.
    return HubSheetScaffold(
      title: 'download.filter_extension'.i18n.fill({
        'count': '${available.length}',
      }),
      subtitle: 'download.search_extensions'.i18n.fill({
        'count': '${available.length}',
      }),
      onClose: () => Navigator.of(context).pop(),
      closeLabel: 'download.close_sheet'.i18n,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SheetSearchField(
            hint: 'download.search_extensions'.i18n.fill({
              'count': '${available.length}',
            }),
            onChanged: (value) => query.value = value,
          ),
          const SizedBox(height: 12),
          MiruTileGroup(
            children: [
              for (final row in visible)
                FTappable(
                  onPress: () => Navigator.of(context).pop((ext: row.ext)),
                  child: MiruTile(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    // The sheet is pushed above the page's DefaultTextStyle,
                    // so every colour here is explicit -- inherited text
                    // and icons resolved to ~1.1:1 on the sheet surface.
                    leading: Icon(
                      FLucideIcons.blocks,
                      size: 18,
                      color: colors.mutedForeground,
                    ),
                    title: Text(
                      row.ext ?? 'download.all_extensions'.i18n,
                      style: context.theme.typography.body.sm.copyWith(
                        color: colors.foreground,
                        fontWeight: row.ext == current
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                    subtitle: Text(
                      'download.series_count'.i18n.fill({
                        'count': '${row.count}',
                      }),
                      style: context.theme.typography.body.xs2.copyWith(
                        color: colors.mutedForeground,
                      ),
                    ),
                    trailing: row.ext == current
                        ? Icon(
                            FLucideIcons.check,
                            size: 18,
                            color: colors.foreground,
                          )
                        : null,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _SheetSearchField extends HookWidget {
  const _SheetSearchField({required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    return searchField(
      controller: controller,
      hint: hint,
      onChange: onChanged,
      onSubmit: (_) {},
    );
  }
}

class _LibrarySearchField extends HookWidget {
  const _LibrarySearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController();
    return searchField(
      controller: controller,
      hint: 'download.search_library'.i18n,
      onChange: onChanged,
      onSubmit: (_) {},
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({required this.onReset});

  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return MiruCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: Column(
          children: [
            Icon(FLucideIcons.searchX, size: 28, color: colors.mutedForeground),
            const SizedBox(height: 12),
            Text(
              'download.library_empty_title'.i18n,
              style: context.theme.typography.body.sm.copyWith(
                color: colors.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'download.library_empty_hint'.i18n,
              textAlign: TextAlign.center,
              style: context.theme.typography.body.xs.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 12),
            FButton(
              variant: .outline,
              mainAxisSize: .min,
              onPress: onReset,
              child: Text('download.reset_filters'.i18n),
            ),
          ],
        ),
      ),
    );
  }
}
