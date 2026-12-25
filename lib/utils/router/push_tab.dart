import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Pushes [location], a page inside the tab shell. A full-screen page lying
/// over the shell (the video, a reader) is left first: go_router would put the
/// shell on the stack a second time, and its key may be there only once.
void pushTab(BuildContext context, String location, {Object? extra}) {
  final router = GoRouter.of(context);
  final matches = router.routerDelegate.currentConfiguration.matches;
  final shell = matches.whereType<ShellRouteMatch>().lastOrNull;
  if (shell != null && matches.last != shell) {
    router.routerDelegate.navigatorKey.currentState?.popUntil(
      (route) => switch (route.settings) {
        Page(:final key) => key == shell.pageKey,
        _ => false,
      },
    );
  }
  router.push(location, extra: extra);
}
