import 'package:logging/logging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_downloads_page.dart';
import 'package:miru_alpha/ui/features/download/widget/mobile_finish_download.dart';
import 'package:miru_alpha/ui/features/extension_settings/extension_settings.dart';
import 'package:miru_alpha/ui/features/license/license_page.dart';
import 'package:miru_alpha/ui/features/source_code/source_code_page.dart';
import 'package:miru_alpha/ui/core/scaffold/master_pane.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/ui/features/index.dart';
import 'package:miru_alpha/ui/features/main_page.dart';
import 'package:miru_alpha/ui/features/webview/mobile_webview.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/ui/features/dev_tool/dev_tool_page.dart';
import 'package:miru_alpha/ui/features/detail/detail_loading_page.dart';
import 'package:miru_alpha/ui/features/tracking/anilist_search_page.dart';
import 'package:miru_alpha/ui/features/tracking/anilist_progress_page.dart';
import 'package:miru_alpha/ui/features/search/search_page_single_view.dart';
import 'package:miru_alpha/ui/features/home/home.dart';
import 'package:miru_alpha/ui/features/favorite/views/favorite_view.dart';
import 'package:miru_alpha/ui/features/history/views/history_view.dart';
import 'package:miru_alpha/ui/features/search/mobile_search_input_page.dart';
import 'package:miru_alpha/ui/features/search/search.dart';
import 'package:miru_alpha/ui/features/download/views/downloads_hub_host.dart';
import 'package:miru_alpha/ui/features/download/views/full_queue_view.dart';
import 'package:miru_alpha/ui/features/download/views/full_queue_host.dart';
import 'package:miru_alpha/ui/features/download/views/offline_library_host.dart';
import 'package:miru_alpha/ui/features/download/views/offline_series_host.dart';
import 'package:miru_alpha/ui/features/watch/watch.dart';
import 'package:miru_alpha/ui/features/extension/extension.dart';
import 'package:miru_alpha/ui/features/tracking/tracking.dart';

class ParamCache {
  static DetailParam? detailParam;

  static DetailParam getDetailParam(DetailParam? param) {
    if (param != null) {
      detailParam = param;
      return param;
    }
    if (detailParam == null) {
      throw Exception('DetailParam is null');
    }
    return detailParam!;
  }
}

/// Router-scoped logger.
///
/// A child of the app logger so records keep a subsystem tag and still reach
/// `MiruLog`'s `Logger.root.onRecord` listener, which is what appends to
/// `miru.log` and feeds Settings → Logging → Export. `dart:developer`'s `log`
/// bypasses `package:logging` entirely, so anything sent that way is absent
/// from the exported log support actually receives.
final _routerLog = Logger('${logger.name}.router');

class RouterUtil {
  static Page noTransitionPage({
    required Widget child,
    required GoRouterState state,
  }) {
    return NoTransitionPage<void>(
      key: state.pageKey,
      child: MasterPane(pageKey: state.pageKey, child: child),
    );
  }

  static Route<void> createRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: _slideIn,
    );
  }

  /// Up on push, down on pop. Black behind the page: its loading state paints
  /// no background of its own.
  static Page slideUpPage({
    required Widget child,
    required GoRouterState state,
  }) => CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 260),
    transitionsBuilder: (context, animation, _, child) =>
        MediaQuery.disableAnimationsOf(context)
        ? child
        : SlideTransition(
            position: animation.drive(
              Tween(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).chain(CurveTween(curve: Curves.easeOutCubic)),
            ),
            child: child,
          ),
    child: ColoredBox(color: Colors.black, child: child),
  );

  /// Desktop video: [slideUpPage]. By platform, not width: a resize must not
  /// swap the page under a playing video.
  static Page _watchPage(GoRouterState state) {
    final param = state.extra! as WatchParams;
    final child = WatchView(param: param);
    return !DeviceUtil.isMobile && param.type == ExtensionType.bangumi
        ? slideUpPage(state: state, child: child)
        : MaterialPage<void>(
            key: state.pageKey,
            name: state.name ?? state.path,
            child: child,
          );
  }

  /// Phone: slides in like [createRoute]; desktop: instant.
  static Page _sectionPage({
    required BuildContext context,
    required Widget child,
    required GoRouterState state,
  }) => DeviceUtil.isMobileLayout(context)
      ? CustomTransitionPage<void>(
          key: state.pageKey,
          transitionsBuilder: _slideIn,
          child: child,
        )
      : noTransitionPage(state: state, child: child);

  static Widget _slideIn(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => SlideTransition(
    position: animation.drive(
      Tween(
        begin: const Offset(1, 0),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.ease)),
    ),
    child: child,
  );

  /// Reads the optional `?type=` query parameter used by the history / favorite
  /// list routes and converts it into an [ExtensionType] filter.
  ///
  /// The value must be a canonical [ExtensionType] wire string — build it with
  /// [ExtensionTypeRouteParam.routeParam]. An unparseable value is reported
  /// rather than silently clearing the filter, which is what let a mistyped
  /// route look correct while showing unfiltered results.
  static ExtensionType? _listPageType(GoRouterState state) {
    final raw = state.uri.queryParameters['type'];
    if (raw == null || raw.isEmpty) return null;
    final type = ExtensionType.values.firstWhere(
      (e) => e.routeParam == raw,
      orElse: () => ExtensionType.all,
    );
    if (type == ExtensionType.all && raw != ExtensionType.all.routeParam) {
      _routerLog.warning(
        'Ignoring unknown ?type="$raw"; expected one of '
        '${ExtensionType.values.map((e) => e.routeParam).join(', ')}',
      );
    }
    return type == ExtensionType.all ? null : type;
  }

  static final rootNavigatorKey = GlobalKey<NavigatorState>();
  static final rootKey = GlobalKey<NavigatorState>();
  static final GoRoute _buildDetail = GoRoute(
    path: 'detail',
    pageBuilder: (context, state) => DetailPage(
      key: state.pageKey,
      child: DetailLoadingPage.fromParam(
        ParamCache.getDetailParam(state.extra as DetailParam),
      ),
    ),
  );
  static final appRouter = GoRouter(
    navigatorKey: rootNavigatorKey,
    routes: [
      GoRoute(path: '/', redirect: (context, state) => '/home'),
      GoRoute(path: '/license', builder: (context, state) => MiruLicensePage()),
      GoRoute(
        path: '/devTool',
        builder: (context, state) => const DevToolPage(),
      ),
      GoRoute(
        path: '/watch',
        pageBuilder: (context, state) => _watchPage(state),
      ),
      GoRoute(
        path: '/mobileWebView',
        builder: (context, state) {
          final extra = state.extra as WebviewParam;
          return MobileWebViewPage(extMeta: extra.meta, path: extra.url);
        },
      ),
      GoRoute(
        path: '/sourceCode',
        pageBuilder: (context, state) {
          final extra = state.extra as String;
          return noTransitionPage(
            state: state,
            child: SourceCodePage(path: extra),
          );
        },
      ),
      GoRoute(
        path: '/anilistSearch',
        builder: (context, state) {
          final extra = state.extra as AnilistSearchParam;
          return AnilistSearchPage(param: extra);
        },
      ),
      GoRoute(
        path: '/anilistProgress',
        builder: (context, state) {
          final extra = state.extra as AnilistProgressParam;
          return AnilistProgressPage(param: extra);
        },
      ),
      StatefulShellRoute.indexedStack(
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                routes: [
                  GoRoute(
                    path: 'history',
                    pageBuilder: (context, state) => noTransitionPage(
                      state: state,
                      child: HistoryView(type: _listPageType(state)),
                    ),
                  ),
                  // `favorite` moved to its own top-level branch (see below)
                  // so it can be a mobile bottom-nav tab.
                  GoRoute(
                    path: 'download',
                    pageBuilder: (context, state) => noTransitionPage(
                      state: state,
                      child: DeviceUtil.deviceWidget(
                        context: context,
                        desktop: const DesktopDownloadsPage(),
                        mobile: const DownloadsHubHost(),
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'history',
                        pageBuilder: (context, state) => noTransitionPage(
                          state: state,
                          child: DeviceUtil.deviceWidget(
                            context: context,
                            desktop: const DesktopDownloadsPage(tab: .saved),
                            mobile: MobileFinishedDownloadSection(),
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'queue',
                        pageBuilder: (context, state) => noTransitionPage(
                          state: state,
                          child: DeviceUtil.deviceWidget(
                            context: context,
                            desktop: DesktopDownloadsPage(
                              tab: .queue,
                              filter:
                                  state.uri.queryParameters['tab'] ==
                                      'attention'
                                  ? .failed
                                  : null,
                              entry: state.uri.queryParameters['scrollTo'],
                            ),
                            mobile: FullQueueHost(
                              // The hub's attention banner deep-links to
                              // `?tab=attention`, so the user lands on the
                              // failed downloads the banner is talking
                              // about instead of the queue's default "All"
                              // tab and having to find them.
                              initialTab:
                                  state.uri.queryParameters['tab'] ==
                                      'attention'
                                  ? QueueTab.attention
                                  : QueueTab.all,
                              // The hub's slot-card backlog figure deep-links
                              // here with `?scrollTo=<batchId>`; the queue
                              // opens already positioned at that batch.
                              initialScrollTo:
                                  state.uri.queryParameters['scrollTo'],
                            ),
                          ),
                        ),
                      ),
                      GoRoute(
                        path: 'library',
                        pageBuilder: (context, state) => noTransitionPage(
                          state: state,
                          child: DeviceUtil.deviceWidget(
                            context: context,
                            desktop: const DesktopDownloadsPage(tab: .saved),
                            mobile: const OfflineLibraryHost(),
                          ),
                        ),
                        routes: [
                          GoRoute(
                            path: 'series',
                            pageBuilder: (context, state) => noTransitionPage(
                              state: state,
                              child: DeviceUtil.deviceWidget(
                                context: context,
                                desktop: DesktopDownloadsPage(
                                  tab: .saved,
                                  entry:
                                      '${state.uri.queryParameters['package']}|${state.uri.queryParameters['detailUrl']}',
                                ),
                                mobile: OfflineSeriesHost(
                                  package:
                                      state.uri.queryParameters['package'] ??
                                      '',
                                  detailUrl:
                                      state.uri.queryParameters['detailUrl'] ??
                                      '',
                                  title:
                                      state.uri.queryParameters['title'] ?? '',
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
                path: '/home',
                pageBuilder: (context, state) =>
                    noTransitionPage(state: state, child: const HomeView()),
              ),
            ],
          ),
          // Favorite as its own top-level branch (mobile bottom-nav tab #2).
          // The route stays `/home/favorite` (same path as before), but it is
          // now its own branch so `goBranch(1)` lands on it directly instead of
          // being a sub-route of Home reached via a 'View All' card.
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home/favorite',
                pageBuilder: (context, state) => noTransitionPage(
                  state: state,
                  child: FavoriteView(type: _listPageType(state)),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/search',
                pageBuilder: (context, state) => noTransitionPage(
                  state: state,
                  child: SearchView(query: state.extra as String?),
                ),
                routes: [
                  // Pushed by every mobile search bar: the query flow lives here
                  // rather than in the tab, so `/search` stays a source list.
                  GoRoute(
                    path: 'input',
                    // The page is mobile-only; desktop keeps its own overlay, so
                    // falling back to the search view avoids a header-less screen.
                    // `extra` optionally seeds the query (Library bar submit).
                    builder: (context, state) => MasterPane(
                      pageKey: state.pageKey,
                      child: DeviceUtil.deviceWidget(
                        context: context,
                        desktop: const SearchView(),
                        mobile: MobileSearchInputPage(
                          initialQuery: state.extra as String?,
                        ),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'single',
                    pageBuilder: (context, state) {
                      final extra = state.extra as SearchPageParam;
                      return noTransitionPage(
                        state: state,
                        child: SearchPageSingleView(
                          query: extra.query,
                          meta: extra.meta,
                        ),
                      );
                    },
                    routes: [_buildDetail],
                  ),
                  GoRoute(
                    path: 'globalSearch',
                    routes: [_buildDetail],
                    builder: (context, state) {
                      final extra = state.extra as SearchPageParam;
                      return MasterPane(
                        pageKey: state.pageKey,
                        child: SearchPageSingleView(
                          query: extra.query,
                          meta: extra.meta,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          // Extension (and Tracking) as its own branch, placed AFTER Search so
          // the mobile bottom-nav order is Home/Favorite/Search/Extension/
          // Settings (search before the extension store).
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/extension',
                pageBuilder: (context, state) => noTransitionPage(
                  state: state,
                  child: const ExtensionListView(),
                ),
              ),
              GoRoute(
                path: '/tracking',
                pageBuilder: (context, state) =>
                    noTransitionPage(state: state, child: const TrackingView()),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              // The branch's ROOT is the settings LANDING LIST
              // (/settings/general) — every other section hangs off it as a
              // CHILD route, so the navigation stack reads
              // /settings/general > /settings/<section> and Android back
              // from a section pops to the list instead of emptying the
              // stack ("popped the last page off of the stack" assertion).
              GoRoute(
                path: '/settings/general',
                pageBuilder: (context, state) => noTransitionPage(
                  state: state,
                  child: const SettingPage(selected: SideBarName.general),
                ),
                routes: [
                  for (final item in SideBarName.values)
                    if (item != SideBarName.general)
                      GoRoute(
                        path: item.name,
                        pageBuilder: (context, state) => _sectionPage(
                          context: context,
                          state: state,
                          child: SettingPage(selected: item),
                        ),
                      ),
                ],
              ),
              GoRoute(
                path: "/extensionSettings",
                pageBuilder: (context, state) {
                  final param = state.extra as ExtensionSettingParam;
                  return noTransitionPage(
                    state: state,
                    child: ExtensionSettingPage(
                      pkg: param.pkg,
                      name: param.name,
                    ),
                  );
                },
              ),
            ],
          ),
        ],
        pageBuilder: (context, state, navigationShell) {
          // Full-screen (no bottom nav) only for PUSHED detail routes deeper
          // than a top-level tab — e.g. `/search/single/detail`. Top-level tab
          // routes (`/home`, `/home/favorite`, `/search`, `/extension`) keep
          // the nav. `/home/favorite` has 3 path segments like a pushed route,
          // so it must be explicitly excluded or it loses the nav bar.
          final segments = (state.fullPath?.split('/') ?? [])
              .where((s) => s.isNotEmpty)
              .toList();
          final isPushedDetail =
              DeviceUtil.isMobileLayout(context) &&
              // the rail stays: it takes no height from the page
              !DeviceUtil.isTabletLayout(context) &&
              segments.length > 2 &&
              !state.fullPath!.contains('settings') &&
              state.fullPath != '/home/favorite';
          if (isPushedDetail) {
            return noTransitionPage(state: state, child: navigationShell);
          }
          return noTransitionPage(
            state: state,
            child: MainPage(child: navigationShell),
          );
        },
      ),
    ],
  );
}
