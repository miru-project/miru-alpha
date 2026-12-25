import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// Pushes [location], a page inside the tab shell. A full-screen page lying
/// over the shell (the video, a reader) is left first: go_router would put the
/// shell on the stack a second time, and its key may be there only once.
void pushTab(BuildContext context, String location, {Object? extra}) {
  final router = GoRouter.of(context);
  _leaveFullScreen(router);
  router.push(location, extra: extra);
}

/// The title's detail page, from a full-screen page over the shell. Opened
/// from that very page, it goes back to it instead of stacking another.
void openTitleDetail(
  BuildContext context, {
  required ExtensionMeta meta,
  required String url,
}) {
  final router = GoRouter.of(context);
  _leaveFullScreen(router);
  final under = _topExtra(router.routerDelegate.currentConfiguration);
  if (under is DetailParam &&
      under.url == url &&
      under.meta.packageName == meta.packageName) {
    return;
  }
  router.push(
    '/search/single/detail',
    extra: DetailParam(meta: meta, url: url),
  );
}

void _leaveFullScreen(GoRouter router) {
  final matches = router.routerDelegate.currentConfiguration.matches;
  final shell = matches.whereType<ShellRouteMatch>().lastOrNull;
  if (shell == null || matches.last == shell) return;
  router.routerDelegate.navigatorKey.currentState?.popUntil(
    (route) => switch (route.settings) {
      Page(:final key) => key == shell.pageKey,
      _ => false,
    },
  );
}

/// What the page on top was opened with.
Object? _topExtra(RouteMatchList list) {
  if (list.matches.isEmpty) return null;
  var top = list.matches.last;
  while (top is ShellRouteMatch) {
    top = top.matches.last;
  }
  return top is ImperativeRouteMatch ? top.matches.extra : list.extra;
}
