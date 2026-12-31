import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/ui/core/scaffold/master_pane.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

/// Pushes [location], a page inside the tab shell. A full-screen page lying
/// over the shell (the video, a reader) is left first: go_router would put the
/// shell on the stack a second time, and its key may be there only once.
void pushTab(BuildContext context, String location, {Object? extra}) {
  final router = GoRouter.of(context);
  _leaveFullScreen(router);
  router.push(location, extra: extra);
}

/// The title's detail page, from a page of the shell. Already beside that page
/// (tablet), the next title takes its place.
void pushDetail(BuildContext context, DetailParam param) {
  final router = GoRouter.of(context);
  if (!MasterPane.isBeside(context)) {
    router.push('/search/single/detail', extra: param);
    return;
  }
  final open = _topExtra(router.routerDelegate.currentConfiguration);
  if (open is DetailParam &&
      open.url == param.url &&
      open.meta.packageName == param.meta.packageName) {
    return;
  }
  router.pushReplacement('/search/single/detail', extra: param);
}

/// Back from [context]'s own page, with the title open beside it if any.
void leavePage(BuildContext context) {
  final navigator = Navigator.of(context);
  if (MasterPane.isBeside(context)) {
    final page = ModalRoute.of(context);
    navigator.popUntil((route) => route == page || route.isFirst);
  }
  navigator.pop();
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
