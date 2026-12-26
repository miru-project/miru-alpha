import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_dashboard_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/loading_state.dart';
import 'package:miru_alpha/ui/features/history/view_models/history_browse_view_model.dart';
import 'package:miru_alpha/ui/features/history/widget/desktop_history_row.dart';
import 'package:miru_alpha/ui/features/history/widget/desktop_history_tile.dart';
import 'package:miru_alpha/ui/features/history/widget/desktop_history_toolbar.dart';
import 'package:miru_alpha/ui/features/history/widget/history_shared.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/desktop_library.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

const _gutter = 20.0;

/// Desktop History: the phone's filters and date sections in the frame of
/// desktop Favorites; rows in columns, or one grid of covers.
class HistoryDesktopView extends HookConsumerWidget {
  const HistoryDesktopView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = ref.watch(homeDashboardProvider.select((s) => s.type));
    final data = useHistoryBrowse(ref, type: type);
    final loading = ref.watch(historyPageProvider.select((s) => s.loading));
    final (grid, setGrid) = useHistoryGrid();
    final result = data.result;
    final entries = useMemoized(() => historyEntries(result), [result]);
    final blank = data.rows.isEmpty;
    void clear() {
      ref.read(historyBrowseProvider.notifier).clear();
      ref.read(homeDashboardProvider.notifier).setType(ExtensionType.all);
    }

    return MiruScaffold.desktop(
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(_gutter, 10, _gutter, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DesktopLibraryHeader(
                    title: 'common.history'.i18n,
                    count: blank ? null : titleCountLabel(data.rows.length),
                  ),
                  if (!blank) ...[
                    const SizedBox(height: 16),
                    DesktopHistoryToolbar(
                      data: data,
                      grid: grid,
                      onGrid: setGrid,
                      onClear: clear,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (blank && loading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: LoadingState(),
            )
          else if (blank)
            SliverFillRemaining(
              hasScrollBody: false,
              child: DesktopLibraryEmpty(
                icon: FLucideIcons.history,
                title: 'common.history_empty'.i18n,
                body: 'history_tools.empty_hint'.i18n,
                action: 'home.explore'.i18n,
                onAction: () => context.go('/search'),
              ),
            )
          else if (entries.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: DesktopLibraryEmpty(
                icon: FLucideIcons.listFilter,
                title: 'common.no_results'.i18n,
                body: 'history_tools.no_match_hint'.i18n,
                action: 'favorite.clear_filters'.i18n,
                onAction: clear,
              ),
            )
          else if (grid)
            _Covers(
              items: [
                for (final e in entries)
                  if (e is History) e,
              ],
              sources: data.sources,
            )
          else
            _Rows(entries: entries, result: result, sources: data.sources),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.section, required this.count});

  final HistorySection section;
  final int count;

  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 10),
      child: Semantics(
        header: true,
        child: Text.rich(
          TextSpan(
            text: historySectionLabel(section),
            children: [
              TextSpan(
                text: '  $count',
                style: TextStyle(
                  fontWeight: FontWeight.w400,
                  color: context.theme.colors.mutedForeground,
                ),
              ),
            ],
          ),
          style: body.sm.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({
    required this.entries,
    required this.result,
    required this.sources,
  });

  /// [HistorySection] and [History], flat.
  final List<Object> entries;
  final HistoryBrowseResult result;
  final Map<String, ExtensionMeta> sources;

  /// Below this the source column folds into the row's second line.
  static const _wide = 820.0;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.symmetric(
      horizontal: _gutter - DesktopHistoryRow.inset,
    ),
    sliver: SliverLayoutBuilder(
      builder: (context, constraints) => SliverList.builder(
        itemCount: entries.length,
        itemBuilder: (context, i) => switch (entries[i]) {
          final HistorySection section => Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: DesktopHistoryRow.inset,
            ),
            child: _SectionTitle(
              section: section,
              count: result.sections[section]!.length,
            ),
          ),
          final History item => DesktopHistoryRow(
            key: ValueKey(historySeriesKey(item)),
            item: item,
            source: sources[item.package],
            compact: constraints.crossAxisExtent < _wide,
          ),
          _ => const SizedBox.shrink(),
        },
      ),
    ),
  );
}

/// Newest first, on the Favorites grid's measures. No date sections: a day
/// with one title would leave its line empty, so the cover names the day.
class _Covers extends StatelessWidget {
  const _Covers({required this.items, required this.sources});

  final List<History> items;
  final Map<String, ExtensionMeta> sources;

  static const _gap = 16.0;
  static const _minTile = 168.0;

  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(_gutter, 20, _gutter, 0),
    sliver: SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final columns = math.max(
          2,
          ((width + _gap) / (_minTile + _gap)).floor(),
        );
        final tile = (width - _gap * (columns - 1)) / columns;
        return SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: _gap,
            mainAxisSpacing: 24,
            mainAxisExtent:
                tile * 1.5 + DesktopHistoryTile.textBlockHeight(context),
          ),
          itemCount: items.length,
          itemBuilder: (context, i) => DesktopHistoryTile(
            key: ValueKey(historySeriesKey(items[i])),
            item: items[i],
            source: sources[items[i].package],
          ),
        );
      },
    ),
  );
}
