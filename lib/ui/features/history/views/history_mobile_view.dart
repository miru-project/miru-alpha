import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/extension_page_notifier_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/loading_state.dart';
import 'package:miru_alpha/ui/features/download/widget/app_chip_rail.dart';
import 'package:miru_alpha/ui/features/history/view_models/history_browse_view_model.dart';
import 'package:miru_alpha/ui/features/history/widget/history_grid_tile.dart';
import 'package:miru_alpha/ui/features/history/widget/history_row.dart';
import 'package:miru_alpha/ui/features/history/widget/history_source_sheet.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/media_type_tabs.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/ui/features/search/widget/search_page_header.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/watch/history_session.dart';

const _titleExtent = 56.0;

/// Mobile History: pinned search + filters over one entry per series at
/// its latest episode, in date sections: rows, or covers in a grid.
///
/// Filter tiers: media type in the title bar (as on Favorites), then a
/// scrolling rail of status and source pills with live counts. Tap resumes;
/// long-press (⋯ on a row) lists the rest; swiping a row left uncovers its
/// remove button, which removes with undo.
class HistoryMobileView extends HookConsumerWidget {
  const HistoryMobileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyPageProvider.select((s) => s.history));
    final loading = ref.watch(historyPageProvider.select((s) => s.loading));
    final meta = ref.watch(extensionPageProvider.select((s) => s.metaData));
    final filter = ref.watch(historyBrowseProvider);
    final notifier = ref.read(historyBrowseProvider.notifier);
    final searchController = useTextEditingController(text: filter.query);

    final byPackage = useMemoized(
      () => {for (final m in meta) m.packageName: m},
      [meta],
    );
    final rows = useMemoized(() => consolidateLatestBySeries(history), [
      history,
    ]);
    final result = useMemoized(
      () => browseHistory(
        rows,
        filter,
        sourceName: (package) => byPackage[package]?.name ?? package,
        now: DateTime.now(),
      ),
      [rows, filter, byPackage],
    );
    final grid = useState(
      MiruSettings.getSetting<String>(SettingKey.historyLayout) == 'grid',
    );
    final openRow = useValueNotifier<Object?>(null);
    void setGrid(bool value) {
      grid.value = value;
      MiruSettings.setSettingSync(
        SettingKey.historyLayout,
        value ? 'grid' : 'list',
      );
    }

    void resume(History item) =>
        openHistoryWatchSession(context: context, ref: ref, history: item);
    Widget header(HistorySection section) => _SectionHeader(
      section: section,
      count: section == result.sections.keys.first ? result.count : null,
      grid: grid.value,
      onGrid: setGrid,
    );

    // Flat, so the list builds lazily.
    final entries = useMemoized(
      () => <Object>[
        for (final MapEntry(:key, :value) in result.sections.entries) ...[
          key,
          ...value,
        ],
      ],
      [result],
    );

    void clear() {
      searchController.clear();
      notifier.clear();
    }

    return MiruScaffold.mobile(
      childPad: false,
      sliverHeaders: [
        // Title bar: Extension / Search heading, scrolls away; controls stay.
        SimpleSliverHeaderDelegate(
          maxExtent: _titleExtent,
          child: _TitleBar(
            tabs: rows.isEmpty
                ? null
                : MediaTypeTabs(
                    selected: filter.type,
                    onChanged: notifier.setType,
                  ),
          ),
        ),
        // Nothing recorded yet: nothing to search or filter.
        if (rows.isNotEmpty)
          searchHeaderSliver(
            context,
            extent: _controlsExtent(context),
            child: Padding(
              // Outside the hairline: it ends on the page gutter, as Search's.
              padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
              child: Container(
                // Pinned layer's edge: rows slide under it.
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: context.theme.colors.border,
                      width: 0.5,
                    ),
                  ),
                ),
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Center(
                        child: searchField(
                          controller: searchController,
                          hint: 'history_tools.search_hint'.i18n,
                          onChange: notifier.setQuery,
                          onSubmit: notifier.setQuery,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    _FilterRail(
                      result: result,
                      filter: filter,
                      meta: byPackage,
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
      slivers: [
        if (rows.isEmpty && loading)
          const SliverFillRemaining(child: LoadingState())
        else if (rows.isEmpty)
          _EmptyBlock(
            icon: FLucideIcons.history,
            title: 'common.history_empty'.i18n,
            hint: 'history_tools.empty_hint'.i18n,
            action: 'home.explore'.i18n,
            onAction: () => context.push('/search'),
          )
        else if (entries.isEmpty)
          _EmptyBlock(
            icon: FLucideIcons.searchX,
            title: 'common.no_results'.i18n,
            hint: 'history_tools.no_match_hint'.i18n,
            action: 'favorite.clear_filters'.i18n,
            onAction: clear,
          )
        else if (grid.value) ...[
          for (final MapEntry(:key, :value) in result.sections.entries) ...[
            SliverToBoxAdapter(child: header(key)),
            _SectionGrid(
              items: value,
              onResume: resume,
              onMore: (item) => _showActions(context, ref, item),
            ),
          ],
          // Last row clears the nav bar.
          const SliverToBoxAdapter(child: SizedBox(height: 96)),
        ] else
          SliverPadding(
            // Bottom: last row clears the nav bar.
            padding: const EdgeInsets.only(bottom: 96),
            sliver: SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (context, i) => switch (entries[i]) {
                final HistorySection section => header(section),
                final History item => HistoryRow(
                  key: ValueKey(historySeriesKey(item)),
                  item: item,
                  source: byPackage[item.package]?.name,
                  onResume: () => resume(item),
                  onMore: () => _showActions(context, ref, item),
                  onRemove: () => _remove(ref, item),
                  openRow: openRow,
                ),
                _ => const SizedBox.shrink(),
              },
            ),
          ),
      ],
    );
  }
}

void _remove(WidgetRef ref, History item) =>
    removeHistorySeries(ref, item, message: 'history_tools.removed'.i18n);

void _showActions(BuildContext context, WidgetRef ref, History item) =>
    showActionsSheet(
      context: context,
      title: item.title,
      actions: [
        SheetAction(
          label: 'home.resume'.i18n,
          icon: FLucideIcons.play,
          onPress: () => openHistoryWatchSession(
            context: context,
            ref: ref,
            history: item,
          ),
        ),
        SheetAction(
          label: 'history_tools.go_to_detail'.i18n,
          icon: FLucideIcons.info,
          onPress: () => openHistoryDetail(context, ref, item),
        ),
        SheetAction(
          label: 'history_tools.remove'.i18n,
          icon: FLucideIcons.trash2,
          destructive: true,
          onPress: () => _remove(ref, item),
        ),
      ],
    );

/// The tabs' big heading, plus back: History is pushed, not a tab.
class _TitleBar extends StatelessWidget {
  const _TitleBar({this.tabs});

  final Widget? tabs;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.theme.colors.background,
    // Slides up whole as the sliver shrinks, instead of being squashed.
    child: OverflowBox(
      alignment: Alignment.bottomCenter,
      minHeight: _titleExtent,
      maxHeight: _titleExtent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(kPageBackGutter, 2, kPageGutter, 10),
        child: Row(
          children: [
            // Visible arrow on the content edge (12), title at 52.
            const HeaderBack(),
            const SizedBox(width: 4),
            Expanded(
              child: SnapSheetHeader(
                title: 'common.history'.i18n,
                padding: EdgeInsets.zero,
                suffix: [?tabs],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Search field + rail + paddings + hairline; the field grows with text.
double _controlsExtent(BuildContext context) {
  final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
  return 48 * scale + 4 + kAppChipRailHeight + 8 + 1;
}

/// Secondary filter: status, then sources. Tap again to clear; a pill that
/// would list nothing, or everything, is left out.
///
/// Sources scale by count, not by swiping: the [_inlineSources] most used
/// stay in the rail, the pinned button opens the searchable rest. A pick from
/// there joins the rail in front, so the active filter is always on screen.
class _FilterRail extends ConsumerWidget {
  const _FilterRail({
    required this.result,
    required this.filter,
    required this.meta,
  });

  static const _inlineSources = 5;

  final HistoryBrowseResult result;
  final HistoryFilter filter;
  final Map<String, ExtensionMeta> meta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(historyBrowseProvider.notifier);
    final selected = filter.package;
    // One status, or one source, narrows nothing.
    final bothStatuses = result.statusCounts.values.every((n) => n > 0);
    final sources = result.packageCounts.length > 1 || selected != null
        ? [
            for (final MapEntry(:key, :value) in result.packageCounts.entries)
              if (value > 0 || selected == key) key,
          ]
        : const <String>[];
    final top = sources.take(_inlineSources).toList();
    final picked = selected != null && !top.contains(selected)
        ? selected
        : null;
    Widget sourcePill(String package) => _RailPill(
      key: ValueKey(package),
      label: meta[package]?.name ?? package,
      count: result.packageCounts[package] ?? 0,
      selected: selected == package,
      onTap: () => notifier.togglePackage(package),
    );

    Future<void> openSheet() async {
      final pick = await showHistorySourceSheet(
        context,
        counts: {for (final p in sources) p: result.packageCounts[p] ?? 0},
        meta: meta,
        selected: selected,
      );
      if (pick != null) notifier.setPackage(pick.package);
    }

    return AppChipRail(
      actionPadding: const EdgeInsets.only(left: 12),
      action: sources.length > _inlineSources
          ? AppRailActionButton(
              onPress: openSheet,
              icon: FLucideIcons.blocks,
              label: '${'common.all'.i18n} ${sources.length}',
            )
          : null,
      children: [
        if (picked != null) sourcePill(picked),
        for (final MapEntry(key: status, value: count)
            in result.statusCounts.entries)
          if (bothStatuses || filter.status == status)
            _RailPill(
              key: ValueKey(status),
              label: switch (status) {
                HistoryStatus.inProgress => 'history_tools.in_progress'.i18n,
                HistoryStatus.finished => 'home.finished'.i18n,
              },
              count: count,
              selected: filter.status == status,
              onTap: () => notifier.toggleStatus(status),
            ),
        if (top.isNotEmpty && (bothStatuses || filter.status != null))
          Center(
            child: Container(
              width: 1,
              height: 20,
              color: context.theme.colors.border,
            ),
          ),
        for (final package in top) sourcePill(package),
      ],
    );
  }
}

/// [SearchPill], the outline chip Favorites and Search use, centred in the
/// rail's height.
class _RailPill extends StatelessWidget {
  const _RailPill({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    child: Center(
      widthFactor: 1,
      child: SearchPill(
        label: label,
        count: count,
        selected: selected,
        onTap: onTap,
      ),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.section,
    required this.grid,
    required this.onGrid,
    this.count,
  });

  final HistorySection section;

  /// Series listed, on the first header only; the layout switch goes with it.
  final int? count;
  final bool grid;
  final ValueChanged<bool> onGrid;

  @override
  Widget build(BuildContext context) {
    final style = context.theme.typography.body.xs.copyWith(
      color: context.theme.colors.mutedForeground,
    );
    return Padding(
      // First header: the 44 switch brings its own air, and its glyph lines
      // up with the rows' ⋯ column.
      padding: count == null
          ? const EdgeInsets.fromLTRB(kPageGutter, 16, kPageGutter, 4)
          : const EdgeInsets.fromLTRB(kPageGutter, 4, 0, 0),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(switch (section) {
                HistorySection.today => 'history_tools.today'.i18n,
                HistorySection.yesterday => 'common.yesterday'.i18n,
                HistorySection.last7Days => 'history_tools.last_7_days'.i18n,
                HistorySection.last30Days => 'history_tools.last_30_days'.i18n,
                HistorySection.earlier => 'history_tools.earlier'.i18n,
              }, style: style.copyWith(fontWeight: FontWeight.w600)),
            ),
          ),
          if (count != null) ...[
            Expanded(
              child: Text(
                'home.series_count'.i18n.fill({'count': '$count'}),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: style,
              ),
            ),
            // Shows the layout it switches to.
            FButton.icon(
              variant: .ghost,
              semanticsLabel: grid
                  ? 'detail.view_list'.i18n
                  : 'detail.view_grid'.i18n,
              onPress: () => onGrid(!grid),
              child: Icon(
                grid ? FLucideIcons.list : FLucideIcons.layoutGrid,
                color: context.theme.colors.mutedForeground,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One date section as covers: 3 across on a phone, more when wider.
class _SectionGrid extends StatelessWidget {
  const _SectionGrid({
    required this.items,
    required this.onResume,
    required this.onMore,
  });

  static const _spacing = 12.0;
  static const _maxCover = 140.0;

  final List<History> items;
  final ValueChanged<History> onResume;
  final ValueChanged<History> onMore;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final room = constraints.crossAxisExtent - kPageGutter * 2;
      final columns = ((room + _spacing) / (_maxCover + _spacing)).ceil();
      final width = (room - _spacing * (columns - 1)) / columns;
      return SliverPadding(
        padding: const EdgeInsets.fromLTRB(kPageGutter, 4, kPageGutter, 0),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: _spacing,
            mainAxisSpacing: 16,
            mainAxisExtent: HistoryGridTile.extentFor(context, width),
          ),
          itemCount: items.length,
          itemBuilder: (context, i) => HistoryGridTile(
            key: ValueKey(historySeriesKey(items[i])),
            item: items[i],
            width: width,
            onResume: () => onResume(items[i]),
            onMore: () => onMore(items[i]),
          ),
        ),
      );
    },
  );
}

/// Icon, one line on why it's empty, one way out.
class _EmptyBlock extends StatelessWidget {
  const _EmptyBlock({
    required this.icon,
    required this.title,
    required this.hint,
    required this.action,
    required this.onAction,
  });

  final IconData icon;
  final String title;
  final String hint;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 96),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: colors.mutedForeground),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: typography.body.md.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              hint,
              textAlign: TextAlign.center,
              style: typography.body.sm.copyWith(color: colors.mutedForeground),
            ),
            const SizedBox(height: 16),
            FButton(mainAxisSize: .min, onPress: onAction, child: Text(action)),
          ],
        ),
      ),
    );
  }
}
