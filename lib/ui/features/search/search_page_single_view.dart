import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/utils/router/push_tab.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/ui/features/search/widget/search_field.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_filter_bar.dart';
import 'package:miru_alpha/ui/features/search/widget/single_filter_bar.dart';
import 'package:miru_alpha/ui/features/search/widget/search_forui.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/provider/search/search_page_single_provider.dart';
import 'package:miru_alpha/provider/search/current_single_extension.dart';
import 'package:miru_alpha/utils/setting_dir_index.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/search/widget/search_grid_loading.dart';
import 'package:miru_alpha/ui/features/search/widget/search_grid_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Single-extension search results.
///
/// Desktop via window global bar. Mobile owns inline fancy search field that
/// hides on scroll-down (shrink to 0) and reappears on scroll-up, driven by
/// [MiruScaffold] + inner grid scroll direction.
/// Hide the search bar after this much continuous downward scroll.
const double _kHideAfter = 48;

/// Show it again after this much upward scroll, or within this of the top.
const double _kShowAfter = 24;

class SearchPageSingleView extends HookConsumerWidget {
  const SearchPageSingleView({super.key, this.query, required this.meta});
  final String? query;
  final ExtensionMeta meta;

  @override
  Widget build(context, ref) {
    final showPageNumber = MiruSettings.getSettingSync<bool>(
      SettingKey.showPageNumber,
    );
    final scrollController = useScrollController();
    final singleState = ref.watch(searchPageSingleProviderProvider);
    final searchController = useTextEditingController(text: singleState.query);
    final searchVisible = useState(true);
    // signed scroll travel since the last direction change (no rebuilds)
    final scrollTravel = useRef(0.0);

    // Keep controller in sync when provider query changes externally.
    useEffect(() {
      if (searchController.text != singleState.query) {
        searchController.value = TextEditingValue(
          text: singleState.query,
          selection: TextSelection.collapsed(offset: singleState.query.length),
        );
      }
      return null;
    }, [singleState.query]);

    // Clearable X -> propagate empty to provider.
    final controllerText = useValueListenable(searchController).text;
    useEffect(() {
      if (controllerText.isEmpty && singleState.query.isNotEmpty) {
        Future.microtask(
          () =>
              ref.read(searchPageSingleProviderProvider.notifier).setQuery(''),
        );
      }
      return null;
    }, [controllerText]);

    useEffect(() {
      Future.microtask(() {
        ref
            .read(searchPageSingleProviderProvider.notifier)
            .setPkg(meta.packageName);
        ref
            .read(searchPageSingleProviderProvider.notifier)
            .fetchInitialFilters();
        final incoming = query;
        if (incoming != null && incoming.isNotEmpty) {
          ref
              .read(searchPageSingleProviderProvider.notifier)
              .setQuery(incoming);
        }
        // deferred too: it notifies the settings-revision provider, which
        // may not change while this first build runs
        MiruSettings.addRecentExtension(meta.packageName);
      });
      return null;
    }, [meta.packageName]);

    useEffect(() {
      final notifier = ref.read(currentSingleExtensionProvider.notifier);
      Future.microtask(() => notifier.setExtension(meta));
      return () => Future.microtask(() => notifier.setExtension(null));
    }, [meta.packageName]);

    // desktop header folds with the grid; new results start at the top
    final titleFold = useValueNotifier(0.0);
    useEffect(() {
      Future.microtask(() {
        if (context.mounted) titleFold.value = 0;
      });
      return null;
    }, [singleState.query, singleState.appliedFilter]);

    void submit(String value) {
      final trimmed = value.trim();
      ref.read(searchPageSingleProviderProvider.notifier).setQuery(trimmed);
      FocusScope.of(context).unfocus();
    }

    return MiruScaffold.mobile(
      childPad: false,
      sliverHeaders: [
        SimpleSliverHeaderDelegate(
          maxExtent: kSearchHeaderExtent,
          minExtent: kSearchHeaderExtent,
          child: ColoredBox(
            color: context.theme.colors.background,
            child: SearchHeader(
              onBack: () => leavePage(context),
              suffixes: const [SingleFilterHeaderAction()],
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(text: meta.name),
                          if (showPageNumber)
                            TextSpan(
                              text:
                                  '  p.${ref.watch(searchPageSingleProviderProvider.select((v) => v.page))}',
                              style: context.theme.typography.body.xs.copyWith(
                                color: context.theme.colors.mutedForeground,
                                fontWeight: FontWeight.w400,
                              ),
                            ),
                        ],
                      ),
                      overflow: TextOverflow.ellipsis,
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
            ),
          ),
        ),
      ],
      // Desktop searches from the window-edge global bar: no inline field.
      desktopBody: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CollapsingPageTitle(
            offset: titleFold,
            child: DesktopSingleHeader(meta: meta),
          ),
          // outside the grid: stays put (and keeps its open menu) while
          // results scroll or reload
          const DesktopFilterBar(
            padding: EdgeInsets.fromLTRB(
              DesktopSearchGrid.gutter,
              8,
              DesktopSearchGrid.gutter,
              8,
            ),
          ),
          Expanded(
            child: ScrollOffsetReporter(
              offset: titleFold,
              child: _buildGrid(scrollController),
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRect(
            child: AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOutCubic,
              child: searchVisible.value
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(
                        kPageGutter,
                        8,
                        kPageGutter,
                        0,
                      ),
                      child: searchField(
                        controller: searchController,
                        hint: 'common.search_by_keywords'.i18n,
                        onSubmit: submit,
                        style: SearchDeltas.field,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
          // chip per filter + count/clear line (empty without filters)
          const SingleFilterBar(),
          const SizedBox(height: 8),
          Expanded(
            // Hide-on-scroll with hysteresis: a slight pan must not toggle
            // the bar. Hide after kHideAfter px of continuous scroll down,
            // show after kShowAfter px up or near the top; a direction
            // change restarts the count.
            child: NotificationListener<ScrollUpdateNotification>(
              onNotification: (n) {
                if (n.depth != 0) return false;
                final d = n.scrollDelta ?? 0;
                if (d == 0) return false;
                final acc = scrollTravel.value;
                scrollTravel.value = (acc == 0 || acc.sign == d.sign)
                    ? acc + d
                    : d;
                if (n.metrics.pixels <= _kShowAfter) {
                  if (!searchVisible.value) searchVisible.value = true;
                } else if (scrollTravel.value >= _kHideAfter) {
                  if (searchVisible.value) searchVisible.value = false;
                } else if (scrollTravel.value <= -_kShowAfter) {
                  if (!searchVisible.value) searchVisible.value = true;
                }
                return false;
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
                child: _buildGrid(scrollController),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Results grid shared by mobile body and desktop body. Desktop gets it
  /// bare (global bar owns search there); mobile wraps it with the
  /// collapsible search field above.
  Widget _buildGrid(ScrollController scrollController) {
    return LayoutBuilder(
      builder: (context, cons) {
        return Consumer(
          builder: (context, ref, _) {
            final state = ref.watch(searchPageSingleProviderProvider);
            final snapshot = ref.watch(
              fetchExtensionSearchLatestProvider.call(
                meta.packageName,
                1,
                query: state.query,
                filter: state.appliedFilter,
              ),
            );

            return snapshot.when(
              data: (data) => SearchGridView(
                meta: meta,
                scrollController: scrollController,
                cons: cons,
                res: data,
              ),
              error: (err, stack) => ErrorDisplay.grpc(err: err, stack: stack),
              loading: () =>
                  SearchGridLoadingWidget(scrollController: scrollController),
            );
          },
        );
      },
    );
  }
}
