import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:grpc/grpc.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/utils/router/push_tab.dart';
import 'package:miru_alpha/miru_core/grpc_failure.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/search/widget/search_forui.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/grid_view/index.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';
import 'package:miru_alpha/ui/features/search/widget/directory_source_card.dart';
import 'package:miru_alpha/ui/features/search/widget/pinned_extensions_strip.dart';
import 'package:miru_alpha/ui/features/search/widget/search_result_actions.dart';
import 'package:miru_alpha/ui/features/search/widget/search_tile.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/utils/core/date_format.dart';
import 'package:miru_alpha/provider/home/favorite_lookup_provider.dart';
import 'package:miru_alpha/ui/core/platform_widget.dart';
import 'package:miru_alpha/ui/core/scaffold/master_pane.dart';

/// Mobile `/search/single` grid: results and the loading skeleton share it,
/// so the skeleton tiles are exactly the result tiles' size.
SliverGridDelegate searchMobileGrid(double width) =>
    SliverGridDelegateWithFixedCrossAxisCount(
      crossAxisCount: searchMobileColumns(width),
      childAspectRatio: 0.65,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
    );

/// Two on a phone, then as many as keep the tiles near phone size.
int searchMobileColumns(double width) =>
    width < DeviceUtil.tabletSide ? 2 : ((width + 10) / 190).floor();

/// Next-page state below the grid.
enum _More { idle, loading, failed, end }

/// Start the next page this far before the bottom (about a screen of
/// tiles), so a normal scroll rarely waits on it.
const double _kPrefetchExtent = 600;

class SearchGridView extends HookConsumerWidget {
  final List<ExtensionListItem> res;
  final BoxConstraints cons;
  final ScrollController scrollController;
  final ExtensionMeta meta;
  const SearchGridView({
    super.key,
    required this.scrollController,
    required this.cons,
    required this.meta,
    required this.res,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resState = useState(res);
    final result = resState.value;
    final page = useRef(1);
    final more = useState(_More.idle);

    // page 1 changed (query / filters / pull): restart paging from it, and
    // mirror it into the provider (deferred: effects run during build)
    useEffect(() {
      resState.value = res;
      page.value = 1;
      more.value = res.isEmpty ? _More.end : _More.idle;
      Future.microtask(() {
        final n = ref.read(searchPageSingleProviderProvider.notifier);
        n.setResult(res);
        n.setPage(1);
      });
      return null;
    }, [res]);

    Future<void> loadNext() async {
      if (more.value != _More.idle && more.value != _More.failed) return;
      more.value = _More.loading;
      final c = ref.read(searchPageSingleProviderProvider);
      final next = page.value + 1;
      try {
        // same provider + applied filter as page 1: same request shape,
        // same cache
        // auto-dispose provider: hold a subscription until the page lands
        final sub = ref.listenManual(
          fetchExtensionSearchLatestProvider(
            meta.packageName,
            next,
            query: c.query,
            filter: c.appliedFilter,
          ).future,
          (_, _) {},
        );
        final List<ExtensionListItem> items;
        try {
          items = await sub.read();
        } finally {
          sub.close();
        }
        if (!context.mounted) return;
        // sources shift between requests ("Updated" order): page 2 can
        // repeat page 1's tail. Keep only unseen titles (by url); a page with
        // nothing new is the end (no endless loop).
        final seen = {for (final r in resState.value) r.url};
        final fresh = [
          for (final r in items)
            if (seen.add(r.url)) r,
        ];
        if (fresh.isEmpty) {
          more.value = _More.end;
          return;
        }
        resState.value = [...resState.value, ...fresh];
        page.value = next;
        final n = ref.read(searchPageSingleProviderProvider.notifier);
        n.addResult(fresh);
        n.setPage(next);
        more.value = _More.idle;
      } catch (e) {
        if (!context.mounted) return;
        // any failure: footer shows it with Retry; paging is never stuck
        more.value = _More.failed;
        if (e is GrpcError) {
          final f = GrpcFailure.from(e);
          iconsMessageToast(
            title:
                "Failed to get ${c.query.isEmpty ? "latest" : "search"} on ${meta.name}\n"
                "${f.title}: ${f.headline}",
            icon: FLucideIcons.octagonX,
          );
        }
      }
    }

    // near the bottom (also when page 1 does not fill the screen)
    void check() {
      if (!scrollController.hasClients) return;
      final pos = scrollController.position;
      if (more.value == _More.idle &&
          pos.pixels >= pos.maxScrollExtent - _kPrefetchExtent) {
        loadNext();
      }
    }

    useEffect(() {
      scrollController.addListener(check);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) check();
      });
      return () => scrollController.removeListener(check);
    }, [scrollController, result.length, more.value]);

    void open(int index) => pushDetail(
      context,
      DetailParam(
        meta: meta,
        url: result[index].url,
        items: result,
        index: index,
      ),
    );

    final mobile = DeviceUtil.isMobileLayout(context);
    final desktopGrid = DesktopSearchGrid.of(cons.maxWidth);
    final axisCnt = mobile
        ? searchMobileColumns(cons.maxWidth)
        : desktopGrid.columns;
    // loading: finish the current row, then one more row of skeletons
    final remain = result.length % axisCnt;
    final skeletons = more.value == _More.loading
        ? (remain == 0 ? 0 : axisCnt - remain) + axisCnt
        : 0;

    if (result.isEmpty && more.value == _More.end) {
      final q = ref.read(searchPageSingleProviderProvider).query;
      if (!mobile) {
        return CustomScrollView(
          controller: scrollController,
          slivers: [
            SliverToBoxAdapter(child: DesktopSingleHeader(meta: meta)),
            SliverFillRemaining(
              hasScrollBody: false,
              child: _EmptyResults(
                message: q.isEmpty
                    ? 'search.no_titles'.i18n
                    : 'search.no_results'.i18n.fill({'query': q}),
              ),
            ),
          ],
        );
      }
      return _EmptyResults(
        message: q.isEmpty
            ? 'search.no_titles'.i18n
            : 'search.no_results'.i18n.fill({'query': q}),
      );
    }

    final footer = _GridFooter(
      state: more.value,
      count: result.length,
      page: page.value,
      onRetry: loadNext,
    );

    return PlatformWidget(
      desktopWidget: SearchSkeletonPulse(
        child: CustomScrollView(
          controller: scrollController,
          slivers: [
            SliverToBoxAdapter(child: DesktopSingleHeader(meta: meta)),
            SliverPadding(
              padding: desktopGrid.padding,
              sliver: SliverGrid.builder(
                gridDelegate: desktopGrid.delegate,
                itemCount: result.length + skeletons,
                itemBuilder: (context, index) {
                  if (index >= result.length) {
                    return const DesktopResultCardSkeleton(withMeta: true);
                  }
                  final item = result[index];
                  return DesktopResultCard(
                    key: ValueKey(item.url),
                    title: item.title,
                    cover: item.cover,
                    subtitle: itemUpdateLabel(item.update),
                    onTap: () => open(index),
                  );
                },
              ),
            ),
            SliverToBoxAdapter(child: footer),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
      mobileWidget: CustomScrollView(
        controller: scrollController,
        slivers: [
          SliverGrid.builder(
            gridDelegate: searchMobileGrid(cons.maxWidth),
            itemCount: result.length + skeletons,
            itemBuilder: (context, index) {
              if (index >= result.length) return const MobileTileLoadingBox();
              final item = result[index];
              return Consumer(
                key: ValueKey(item.url),
                builder: (context, ref, _) => ContextMenuRegion(
                  label: item.title,
                  actions: () =>
                      searchResultActions(context, ref, meta: meta, item: item),
                  builder: (context, openMenu) => OpenTitleMark(
                    package: meta.packageName,
                    url: item.url,
                    child: SearchTile(
                      onTap: () => open(index),
                      onLongPress: openMenu,
                      title: item.title,
                      cover: item.cover,
                      update: itemUpdateLabel(item.update),
                      favorite: watchIsFavorite(
                        ref,
                        meta.packageName,
                        item.url,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          SliverToBoxAdapter(child: footer),
        ],
      ),
    );
  }
}

/// Under the grid: page info while more may come, "End of results" at the
/// end, the failed page with Retry. Loading shows skeleton tiles instead.
class _GridFooter extends StatelessWidget {
  const _GridFooter({
    required this.state,
    required this.count,
    required this.page,
    required this.onRetry,
  });

  final _More state;
  final int count;
  final int page;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final muted = t.typography.body.xs.copyWith(
      color: t.colors.mutedForeground,
    );
    final results = searchPlural(
      'search.results_count',
      count,
    ).i18n.fill({'count': '$count'});
    final Widget child = switch (state) {
      _More.loading => const SizedBox.shrink(),
      _More.idle => Text(
        'search.results_page'.i18n.fill({'count': results, 'page': '$page'}),
        style: muted,
      ),
      _More.end => Text(
        'search.end_of_results'.i18n.fill({'count': results}),
        style: muted,
      ),
      _More.failed => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              'search.page_failed'.i18n.fill({'page': '${page + 1}'}),
              style: muted.copyWith(color: t.colors.destructive),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 12),
          FButton(
            variant: .outline,
            size: .sm,
            mainAxisSize: .min,
            onPress: onRetry,
            prefix: const Icon(FLucideIcons.rotateCw),
            child: Text('search.retry'.i18n),
          ),
        ],
      ),
    };
    return Padding(
      padding: EdgeInsets.symmetric(vertical: state == _More.loading ? 8 : 16),
      child: Center(child: child),
    );
  }
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(kSearchSheetGutter),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              FLucideIcons.searchX,
              size: 32,
              color: t.colors.mutedForeground,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: t.typography.body.sm.copyWith(
                color: t.colors.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Desktop `/search/single` grid geometry, shared by results and the
/// first-page skeleton so the swap is tile-for-tile.
class DesktopSearchGrid {
  const DesktopSearchGrid._(this.columns, this.tileWidth);

  static const double gutter = 24;
  static const double gap = 16;
  static const double rowGap = 24;
  static const double minTile = 168;

  final int columns;
  final double tileWidth;

  factory DesktopSearchGrid.of(double width) {
    final inner = (width - 2 * gutter).clamp(minTile, double.infinity);
    final cols = ((inner + gap) / (minTile + gap)).floor().clamp(1, 12);
    return DesktopSearchGrid._(cols, (inner - (cols - 1) * gap) / cols);
  }

  EdgeInsets get padding => const EdgeInsets.fromLTRB(gutter, 8, gutter, 0);

  SliverGridDelegate get delegate => SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    crossAxisSpacing: gap,
    mainAxisSpacing: rowGap,
    mainAxisExtent: DesktopResultCard.heightForWidth(tileWidth, withMeta: true),
  );
}

/// Desktop page header: source mark + name (+ NSFW), then type and what the
/// grid shows (latest or results for the query).
class DesktopSingleHeader extends ConsumerWidget {
  const DesktopSingleHeader({super.key, required this.meta});
  final ExtensionMeta meta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = ref.watch(
      searchPageSingleProviderProvider.select((s) => s.query),
    );
    final colors = context.theme.colors;
    final typo = context.theme.typography.body;
    final what = query.isEmpty
        ? 'search.browse_latest'.i18n
        : 'search.results_for'.i18n.fill({'query': query});
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        DesktopSearchGrid.gutter,
        DesktopSearchGrid.gutter,
        DesktopSearchGrid.gutter,
        DesktopSearchGrid.gutter - 8,
      ),
      child: Row(
        children: [
          RailSourceIcon(meta: meta, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        meta.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typo.xl.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: colors.foreground,
                        ),
                      ),
                    ),
                    if (meta.nsfw) ...[
                      const SizedBox(width: 8),
                      FBadge(
                        variant: .destructive,
                        child: Text('extension.nsfw'.i18n),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${directorySourceTypeLabel(meta.type)} · $what',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typo.sm.copyWith(color: colors.mutedForeground),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
