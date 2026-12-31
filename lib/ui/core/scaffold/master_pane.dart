import 'package:flutter/scheduler.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/scaffold/pane_media.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';

/// Tablet on its side: a title opens beside the page it was tapped on.
///
/// The page stays where it was in the tab's stack, alive under the detail's
/// route, and only gives up its right part ([MasterPane]); the detail's route
/// ([DetailPage]) leaves the left part see- and tap-through. Anywhere else the
/// detail covers the page, as on a phone.
double _masterWidth(double room) => (room * .36).clamp(360.0, 420.0);

/// One and the same motion for both sides, so their edges stay together: the
/// page narrows as the title comes in, and widens as it leaves.
const _motion = Duration(milliseconds: 280);
const _curve = Curves.easeInOutCubicEmphasized;

/// One title giving way to another.
const _swap = Duration(milliseconds: 160);

/// Every page of the tab shell sits in one. [pageKey] is its route's.
class MasterPane extends StatefulWidget {
  const MasterPane({super.key, required this.pageKey, required this.child});

  final LocalKey pageKey;
  final Widget child;

  /// Whether a title is open beside [context]'s page.
  static bool isBeside(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_MasterScope>()?.beside ?? false;

  /// The title open beside [context]'s page.
  static DetailParam? openOf(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_MasterScope>();
    return scope?.beside ?? false ? scope!.open : null;
  }

  @override
  State<MasterPane> createState() => _MasterPaneState();
}

class _MasterPaneState extends State<MasterPane>
    with SingleTickerProviderStateMixin {
  /// 0 = all the room, 1 = beside a title.
  late final _side = AnimationController(vsync: this, duration: _motion);
  GoRouterDelegate? _router;
  bool _underDetail = false;
  DetailParam? _open;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.maybeOf(context)?.routerDelegate;
    if (router == _router) return;
    _router?.removeListener(_look);
    _router = router?..addListener(_look);
    _read();
    _side.value = _underDetail ? 1 : 0;
  }

  @override
  void dispose() {
    _side.dispose();
    _router?.removeListener(_look);
    super.dispose();
  }

  void _look() {
    if (!mounted) return;
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _look());
      return;
    }
    final (under, open) = (_underDetail, _open);
    _read();
    if (under == _underDetail && open == _open) return;
    setState(() {});
    if (under == _underDetail) return;
    final to = _underDetail ? 1.0 : 0.0;
    // upright the title covers the page: nothing to see moving
    if (!DeviceUtil.isTwoPane(context) ||
        MediaQuery.disableAnimationsOf(context)) {
      _side.value = to;
    } else {
      _side.animateTo(to);
    }
  }

  void _read() {
    final pages =
        _router?.currentConfiguration.matches
            .whereType<ShellRouteMatch>()
            .lastOrNull
            ?.matches ??
        const [];
    final at = pages.indexWhere((m) => m.pageKey == widget.pageKey);
    // another tab is in front: as it was
    if (at < 0) return;
    final above = pages.elementAtOrNull(at + 1);
    _underDetail = above?.matchedLocation.endsWith('/detail') ?? false;
    _open = switch (above) {
      ImperativeRouteMatch(matches: RouteMatchList(:final DetailParam extra))
          when _underDetail =>
        extra,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final twoPane = DeviceUtil.isTwoPane(context);
    final beside = _underDetail && twoPane;
    final room = MediaQuery.widthOf(context);
    // one shape for both: the page keeps its state
    return _MasterScope(
      beside: beside,
      open: _open,
      child: AnimatedBuilder(
        animation: _side,
        child: widget.child,
        builder: (context, child) {
          final spare = twoPane
              ? (room - _masterWidth(room)) * _curve.transform(_side.value)
              : 0.0;
          return Padding(
            padding: EdgeInsets.only(right: spare),
            child: PaneMedia(
              width: room - spare,
              right: !beside,
              child: child!,
            ),
          );
        },
      ),
    );
  }
}

class _MasterScope extends InheritedWidget {
  const _MasterScope({
    required this.beside,
    required this.open,
    required super.child,
  });

  final bool beside;
  final DetailParam? open;

  @override
  bool updateShouldNotify(_MasterScope old) =>
      old.beside != beside || old.open != open;
}

/// Rings the tile of the title that is open beside the list.
class OpenTitleMark extends StatelessWidget {
  const OpenTitleMark({
    super.key,
    required this.package,
    required this.url,
    required this.child,
  });

  final String package;
  final String url;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final open = MasterPane.openOf(context);
    final on = open?.url == url && open?.meta.packageName == package;
    final colors = context.theme.colors;
    final radius = context.theme.style.borderRadius.md;
    BoxDecoration ring(Color color, double width) => BoxDecoration(
      borderRadius: radius,
      border: on ? Border.all(color: color, width: width) : null,
    );
    // two tones: one of them stands out from any cover
    return Semantics(
      selected: on ? true : null,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: ring(colors.primaryInk, 3),
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: ring(colors.background, 5),
          child: child,
        ),
      ),
    );
  }
}

/// A title's page: beside the page under it when there is room, else over it.
class DetailPage extends Page<void> {
  const DetailPage({required LocalKey super.key, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _DetailRoute(this);
}

class _DetailRoute extends PageRoute<void>
    with MaterialRouteTransitionMixin<void> {
  _DetailRoute(DetailPage page) : super(settings: page);

  /// Titles open per tab: the next one fades in over the last.
  static final _open = Expando<int>();
  late final NavigatorState _tab;
  bool _swaps = false;

  /// The tab's screen, without listening to it.
  MediaQueryData get _media =>
      navigator?.context.getInheritedWidgetOfExactType<MediaQuery>()?.data ??
      const MediaQueryData();

  bool get _beside => DeviceUtil.isTwoPaneSize(_media.size);

  @override
  void install() {
    _tab = navigator!;
    final others = _open[_tab] ?? 0;
    _open[_tab] = others + 1;
    _swaps = others > 0;
    super.install();
  }

  @override
  void dispose() {
    _open[_tab] = (_open[_tab] ?? 1) - 1;
    super.dispose();
  }

  @override
  Widget buildContent(BuildContext context) =>
      _DetailPane(route: this, child: (settings as DetailPage).child);

  @override
  bool get maintainState => true;

  @override
  bool get opaque => !_beside;

  @override
  Duration get transitionDuration => !_beside
      ? super.transitionDuration
      : _media.disableAnimations
      ? Duration.zero
      : _swaps
      ? _swap
      : _motion;

  @override
  Duration get reverseTransitionDuration => !_beside
      ? super.reverseTransitionDuration
      : _media.disableAnimations
      ? Duration.zero
      : _motion;

  /// The page under it plays no exit where it may have to stay in view.
  @override
  bool canTransitionFrom(TransitionRoute<dynamic> previousRoute) =>
      _media.size.shortestSide < DeviceUtil.tabletSide - 80 &&
      super.canTransitionFrom(previousRoute);

  @override
  Widget buildModalBarrier() {
    final barrier = super.buildModalBarrier();
    return Builder(
      builder: (context) =>
          DeviceUtil.isTwoPane(context) ? const SizedBox.shrink() : barrier,
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!DeviceUtil.isTwoPane(context)) {
      return super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    final room = MediaQuery.widthOf(context);
    final width = room - _masterWidth(room);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final leaving = animation.status == AnimationStatus.reverse;
        return _swaps && !leaving
            ? Opacity(opacity: animation.value, child: child)
            : Transform.translate(
                offset: Offset(
                  width * (1 - _curve.transform(animation.value)),
                  0,
                ),
                child: child,
              );
      },
    );
  }
}

class _DetailPane extends StatelessWidget {
  const _DetailPane({required this.route, required this.child});

  final _DetailRoute route;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final beside = DeviceUtil.isTwoPane(context);
    // the screen was turned: the page under it shows, or rests again
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (route.isActive && (route.animation?.isCompleted ?? false)) {
        route.overlayEntries.firstOrNull?.opaque = !beside;
      }
    });
    final room = MediaQuery.widthOf(context);
    final left = beside ? _masterWidth(room) : 0.0;
    return Padding(
      padding: EdgeInsets.only(left: left),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: beside
              ? Border(left: BorderSide(color: context.theme.colors.border))
              : null,
        ),
        child: PaneRoot(
          active: beside,
          child: PaneMedia(width: room - left, left: !beside, child: child),
        ),
      ),
    );
  }
}
