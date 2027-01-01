import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/search/search_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/search/widget/directory_source_card.dart';
import 'package:miru_alpha/ui/features/search/widget/search_dir_view_toggle.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/ui/features/search/widget/source_directory_table.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// The empty-query landing: the downloaded-sources directory.
///
/// A visibility tab row (All Active / Pinned / Unpinned / Hidden) + a media
/// filter + sort + direction, then the source cards grouped by visibility. It
/// shares the provider's source filters with the results view, so the directory
/// and the results render one truth.
class SearchSourcesDirectory extends HookConsumerWidget {
  const SearchSourcesDirectory({super.key, required this.viewMode});

  /// Owned by the page: the switch renders in the page title row.
  final SearchDirViewMode viewMode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchPageProvider);
    final notifier = ref.read(searchPageProvider.notifier);
    final colors = context.theme.colors;
    final sortAsc = useState(true);

    void togglePin(ExtensionMeta meta) {
      final next = {...state.existedPinnedExtensions};
      if (!next.remove(meta.packageName)) {
        next.add(meta.packageName);
      }
      MiruSettings.setSettingSync(SettingKey.pinnedExtension, next.toString());
      notifier.setExistedPinnedExtensions(next);
    }

    void toggleHide(ExtensionMeta meta) {
      final next = {...state.hiddenExtensions};
      if (!next.remove(meta.packageName)) {
        next.add(meta.packageName);
      }
      MiruSettings.setSettingSync(SettingKey.hiddenExtension, next.toString());
      notifier.setHiddenExtensions(next);
    }

    final dir = sortAsc.value ? 1 : -1;
    final active = state.visibleMetaData;
    final pinned = active
        .where((e) => state.existedPinnedExtensions.contains(e.packageName))
        .toList();
    final normal = active
        .where(
          (e) =>
              !state.existedPinnedExtensions.contains(e.packageName) &&
              !state.hiddenExtensions.contains(e.packageName),
        )
        .toList();
    final hidden = state.metaData
        .where((e) => state.hiddenExtensions.contains(e.packageName))
        .toList();

    final visible = switch (state.sourceStatus) {
      SearchSourceStatus.all => active,
      SearchSourceStatus.pinned => pinned,
      SearchSourceStatus.unpinned => normal,
      SearchSourceStatus.hidden => hidden,
    };
    final sorted = [...visible];
    switch (state.sourceSort) {
      case SearchSourceSort.pinned:
        sorted.sort((a, b) {
          final rank = _pinRank(state, a).compareTo(_pinRank(state, b));
          return rank != 0 ? rank : a.name.compareTo(b.name);
        });
      case SearchSourceSort.name:
        sorted.sort((a, b) => a.name.compareTo(b.name));
      case SearchSourceSort.version:
        sorted.sort((a, b) => b.version.compareTo(a.version));
      case SearchSourceSort.type:
        sorted.sort((a, b) {
          final d = a.type.index.compareTo(b.type.index);
          return (d != 0 ? d : a.name.compareTo(b.name)) * dir;
        });
      case SearchSourceSort.lang:
        sorted.sort((a, b) {
          final d = a.lang.compareTo(b.lang);
          return (d != 0 ? d : a.name.compareTo(b.name)) * dir;
        });
    }
    if (!sortAsc.value) {
      // Groups keep their pinned-first identity; the direction reorders within
      // the whole visible set (mock parity).
      final reversed = sorted.reversed.toList();
      sorted
        ..clear()
        ..addAll(reversed);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Visibility tabs left; media/sort/direction right. Wide windows get
        // the justified Row; narrow ones fall back to a Wrap (a plain Row clips
        // its tail).
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 980;
            final tabs = MiruSegmentedControl<SearchSourceStatus>(
              segments: [
                MiruSegment(
                  value: SearchSourceStatus.all,
                  label: 'search.dir_active'.i18n.fill({
                    'count': '${active.length}',
                  }),
                ),
                MiruSegment(
                  value: SearchSourceStatus.pinned,
                  label: 'search.dir_pinned'.i18n.fill({
                    'count': '${pinned.length}',
                  }),
                ),
                MiruSegment(
                  value: SearchSourceStatus.unpinned,
                  label: 'search.dir_normal'.i18n.fill({
                    'count': '${normal.length}',
                  }),
                ),
                MiruSegment(
                  value: SearchSourceStatus.hidden,
                  label: 'search.dir_hidden'.i18n.fill({
                    'count': '${hidden.length}',
                  }),
                ),
              ],
              selected: state.sourceStatus,
              onSelected: notifier.setSourceStatus,
              intrinsicWidth: true,
              // A `muted` track on the page canvas left the four options
              // reading as one undifferentiated run of white labels; the
              // control sits one step above the page instead, ringed in a
              // heavier border, and the unselected labels step back so the
              // selected segment stays the heaviest thing in the row.
              trackColor: colors.card,
              trackBorderColor: colors.foreground.withValues(alpha: 0.14),
              dimUnselectedText: true,
            );
            final controls = [
              // The media select drives the provider's real content-type
              // filter (it used to write a field nothing consumed).
              SizedBox(
                width: 150,
                child: FSelect<ExtensionType?>(
                  control: .lifted(
                    value: state.selectedType,
                    onChange: notifier.setContentType,
                  ),
                  hint: '${'search.media_label'.i18n}: ${'common.all'.i18n}',
                  items: {
                    '${'search.media_label'.i18n}: ${'common.all'.i18n}': null,
                    for (final t in kSearchContentTypes)
                      '${'search.media_label'.i18n}: ${searchContentTypeLabel(t)}':
                          t,
                  },
                ),
              ),
              SizedBox(
                width: 170,
                child: FSelect<SearchSourceSort>(
                  control: .lifted(
                    value: state.sourceSort,
                    onChange: (v) =>
                        notifier.setSourceSort(v ?? SearchSourceSort.pinned),
                  ),
                  hint: 'search.sort_label'.i18n,
                  items: {
                    for (final value in SearchSourceSort.values)
                      '${'search.sort_label'.i18n}: ${searchSourceSortLabel(value)}':
                          value,
                  },
                ),
              ),
              FButton.icon(
                variant: .outline,
                size: .sm,
                onPress: () => sortAsc.value = !sortAsc.value,
                semanticsLabel: 'search.sort_direction'.i18n,
                child: Icon(
                  sortAsc.value ? FLucideIcons.arrowUp : FLucideIcons.arrowDown,
                  size: 15,
                  color: colors.mutedForeground,
                ),
              ),
            ];
            if (wide) {
              return Row(
                children: [
                  tabs,
                  const Spacer(),
                  for (final (i, c) in controls.indexed) ...[
                    if (i > 0) const SizedBox(width: 6),
                    c,
                  ],
                ],
              );
            }
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [tabs, ...controls],
            );
          },
        ),
        const SizedBox(height: 12),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (sorted.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Center(
                      child: Text(
                        'search.dir_empty'.i18n,
                        style: context.theme.typography.body.md.copyWith(
                          color: context.theme.colors.mutedForeground,
                        ),
                      ),
                    ),
                  )
                else if (state.sourceStatus == SearchSourceStatus.all &&
                    state.sourceSort == SearchSourceSort.pinned)
                  ..._groupedSections(
                    context,
                    state,
                    sorted,
                    viewMode,
                    togglePin,
                    toggleHide,
                  )
                else if (viewMode == SearchDirViewMode.list)
                  SourceDirectoryTable(
                    rows: [
                      for (final meta in sorted)
                        _rowData(context, state, meta, togglePin, toggleHide),
                    ],
                  )
                else
                  _cardGrid(context, state, sorted, togglePin, toggleHide),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// The grouped landing: "Pinned Extensions (n)" then "Unpinned Extensions
  /// (n)", each a card grid or list rows.
  List<Widget> _groupedSections(
    BuildContext context,
    SearchPageState state,
    List<ExtensionMeta> sorted,
    SearchDirViewMode viewMode,
    void Function(ExtensionMeta) togglePin,
    void Function(ExtensionMeta) toggleHide,
  ) {
    final pinned = sorted.where((e) => _pinRank(state, e) == 0).toList();
    final normal = sorted.where((e) => _pinRank(state, e) == 1).toList();

    List<Widget> section(
      String title,
      int count,
      List<ExtensionMeta> rows,
      bool isPinned,
      bool trailingGap,
    ) => [
      _SectionHeader(title: title, count: count),
      const SizedBox(height: 8),
      if (viewMode == SearchDirViewMode.list)
        SourceDirectoryTable(
          rows: [
            for (final meta in rows)
              _rowData(
                context,
                state,
                meta,
                togglePin,
                toggleHide,
                pinned: isPinned,
              ),
          ],
        )
      else
        _cardGrid(context, state, rows, togglePin, toggleHide),
      if (trailingGap) const SizedBox(height: 16),
    ];

    return [
      if (pinned.isNotEmpty)
        ...section(
          'search.dir_pinned_section'.i18n,
          pinned.length,
          pinned,
          true,
          true,
        ),
      if (normal.isNotEmpty)
        ...section(
          'search.dir_normal_section'.i18n,
          normal.length,
          normal,
          false,
          false,
        ),
    ];
  }

  SourceDirectoryRowData _rowData(
    BuildContext context,
    SearchPageState state,
    ExtensionMeta meta,
    void Function(ExtensionMeta) togglePin,
    void Function(ExtensionMeta) toggleHide, {
    bool? pinned,
  }) => SourceDirectoryRowData(
    meta: meta,
    pinned: pinned ?? state.existedPinnedExtensions.contains(meta.packageName),
    hidden: state.hiddenExtensions.contains(meta.packageName),
    onOpen: () =>
        context.push('/search/single', extra: SearchPageParam(meta: meta)),
    onTogglePin: () => togglePin(meta),
    onToggleHide: () => toggleHide(meta),
  );

  Widget _cardGrid(
    BuildContext context,
    SearchPageState state,
    List<ExtensionMeta> list,
    void Function(ExtensionMeta) togglePin,
    void Function(ExtensionMeta) toggleHide,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 16.0;
        final columns = (constraints.maxWidth / 460).floor().clamp(1, 2);
        // The card has a fixed intrinsic height (90px: 66 content + 24
        // padding), so the grid must not stretch its cells to a guessed
        // aspect ratio — that left ~62px of dead space under every card and
        // made rows impossible to align with the section header.
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: list.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: gap,
            mainAxisSpacing: gap,
            mainAxisExtent: 90,
          ),
          itemBuilder: (context, i) {
            final meta = list[i];
            return DirectorySourceCard(
              key: ValueKey(meta.packageName),
              meta: meta,
              pinned: state.existedPinnedExtensions.contains(meta.packageName),
              hidden: state.hiddenExtensions.contains(meta.packageName),
              onOpen: () => context.push(
                '/search/single',
                extra: SearchPageParam(meta: meta),
              ),
              onTogglePin: () => togglePin(meta),
              onToggleHide: () => toggleHide(meta),
            );
          },
        );
      },
    );
  }

  static int _pinRank(SearchPageState state, ExtensionMeta e) =>
      state.existedPinnedExtensions.contains(e.packageName) ? 0 : 1;
}

/// A directory section's heading: title + count chip.
class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    final typography = context.theme.typography;
    return Row(
      children: [
        Text(
          title,
          style: typography.body.lg.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(width: 8),
        SmallBadge(label: '$count', variant: .outline),
      ],
    );
  }
}
