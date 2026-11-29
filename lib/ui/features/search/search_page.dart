import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/extension_provider.dart';
import 'package:miru_alpha/ui/features/search/desktop_search_page.dart';
import 'package:miru_alpha/ui/features/search/mobile_search_page.dart';
import 'package:miru_alpha/ui/core/platform_widget.dart';

/// The `/search` surface. Platform-based (not width-based): the debug shell
/// runs the app inside a 412px phone frame, so a MediaQuery width switch would
/// always pick mobile on desktop. The desktop body is the frame passthrough,
/// exactly like the extension and download pages.
class SearchPage extends HookWidget {
  const SearchPage({super.key, this.search});
  final String? search;

  @override
  Widget build(BuildContext context) {
    _watchRouteForCacheReset(context);

    return PlatformWidget(
      mobileWidget: const MobileSearchPage(),
      desktopWidget: DesktopSearchPage(search: search),
    );
  }

  /// Drops the page-scoped result cache when this route stops being the active
  /// one.
  ///
  /// The shell is a `StatefulShellRoute.indexedStack`, so the page is never
  /// disposed when the user switches tabs — `dispose` would never run, and
  /// `GoRouterState.of` alone does not rebuild the branch. Listening to the
  /// router delegate is what actually observes the departure: filters and
  /// sorts inside the page keep the cache, leaving the page drops it.
  static void _watchRouteForCacheReset(BuildContext context) {
    final router = GoRouter.of(context);
    final delegate = router.routerDelegate;
    useEffect(() {
      bool isOnSearch() {
        final path = delegate.currentConfiguration.uri.path;
        return path == '/search' || path.startsWith('/search/');
      }

      void onChange() {
        if (!isOnSearch()) clearSearchResultCache();
      }

      if (!isOnSearch()) clearSearchResultCache();
      delegate.addListener(onChange);
      return () => delegate.removeListener(onChange);
    }, const []);
  }
}
