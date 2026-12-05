import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/download_library_row.dart';
import 'package:miru_alpha/ui/features/download/widget/download_media_chips.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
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
      childPad: false,
      sliverHeaders: [
        StaticSliverHeaderDelegate(
          maxExtent: 56,
          minExtent: 56,
          child: DownloadsScreenHeader(
            title: 'download.offline_library'.i18n,
            // The header count follows the same filtered list the rows come from, so a
            // filter can never make it contradict the summary strip.
            count: '${visible.length}',
            // The title bar holds the title, its count and ONE compact
            // action group — the same shape as the Favorites tab. The sort
            // control lives on the chip row's right end instead, so the
            // bar never crowds the title into an ellipsis.
            trailing: _ExtensionFilterButton(
              available: availableExts,
              current: extFilter.value,
              onChanged: (value) => extFilter.value = value,
            ),
          ),
        ),
      ],
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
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
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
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
              ],
            ),
          ),
        ),
        // The summary bar: what the list holds on the left, how it is
        // ordered on the right. The sort control is a ghost button here —
        // a secondary control about the list below, not a filter on it.
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'download.library_summary'.i18n.fill({
                      'count': '${visible.length}',
                      'size': formatBytes(_totalBytes(visible)),
                    }),
                    style: context.theme.typography.body.xs2.copyWith(
                      color: context.theme.colors.mutedForeground,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AppRailActionButton(
                  onPress: () => sort.value = LibrarySort
                      .values[(sort.value.index + 1) % LibrarySort.values.length],
                  label: sort.value.label,
                  icon: FLucideIcons.arrowUpDown,
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: visible.isEmpty
                ? _EmptyLibrary(
                    onReset: () {
                      filter.value = DownloadMediaFilter.all;
                      extFilter.value = null;
                      query.value = '';
                    },
                  )
                : MiruCard(
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < visible.length; i++) ...[
                          DownloadLibraryRow(
                            entry: visible[i],
                            onTap: () => onOpenEntry(visible[i]),
                          ),
                          if (i != visible.length - 1) const FDivider(),
                        ],
                      ],
                    ),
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

Future<String?> _showExtensionPicker(
  BuildContext context, {
  required Map<String, int> available,
  required String? current,
}) {
  return showFSheet<String?>(
    context: context,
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

    return Container(
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: colors.border,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'download.filter_extension'.i18n.fill({
                    'count': '${available.length}',
                  }),
                  style: context.theme.typography.body.sm,
                ),
              ),
              FButton.icon(
                variant: .ghost,
                size: .sm,
                onPress: () => Navigator.of(context).pop(),
                // The glyph alone says nothing to a screen reader.
                semanticsLabel: 'download.close_sheet'.i18n,
                child: const Icon(FLucideIcons.x),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _SheetSearchField(
            hint: 'download.search_extensions'.i18n.fill({
              'count': '${available.length}',
            }),
            onChanged: (value) => query.value = value,
          ),
          const SizedBox(height: 12),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final row in visible)
                    FTile(
                      selected: row.ext == current,
                      prefix: const Icon(FLucideIcons.blocks, size: 18),
                      title: Text(row.ext ?? 'download.all_extensions'.i18n),
                      subtitle: Text('${row.count}'),
                      onPress: () => Navigator.of(context).pop(row.ext),
                    ),
                ],
              ),
            ),
          ),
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

/// The extension filter as a trailing button on the search row.
///
/// It replaces what used to be a whole row of its own. The button shows the
/// active extension when one is picked and the plain blocks icon otherwise,
/// so the row stays one line tall. An active filter also tints the button,
/// because a filter the user cannot see is a filter they forget is on.
class _ExtensionFilterButton extends StatelessWidget {
  const _ExtensionFilterButton({
    required this.available,
    required this.current,
    required this.onChanged,
  });

  final Map<String, int> available;
  final String? current;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final active = current != null;
    return FButton(
      variant: active ? .secondary : .outline,
      size: .sm,
      onPress: () async {
        final picked = await _showExtensionPicker(
          context,
          available: available,
          current: current,
        );
        onChanged(picked);
      },
      semanticsLabel: 'download.filter_extension'.i18n.fill({
        'count': '${available.length}',
      }),
      child: active
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(FLucideIcons.blocks, size: 14),
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 56),
                  child: Text(
                    current!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            )
          : const Icon(FLucideIcons.blocks, size: 16),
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
            Text(
              'download.library_empty_title'.i18n,
              style: context.theme.typography.body.xs2,
            ),
            const SizedBox(height: 4),
            Text(
              'download.library_empty_hint'.i18n,
              textAlign: TextAlign.center,
              style: context.theme.typography.body.xs2.copyWith(
                color: colors.mutedForeground,
              ),
            ),
            const SizedBox(height: 12),
            FButton(
              variant: .outline,
              size: .sm,
              onPress: onReset,
              child: Text('download.reset_filters'.i18n),
            ),
          ],
        ),
      ),
    );
  }
}
