/// Mobile item actions: the pressed item is lifted over a blurred page with
/// its menu beside it. Replaces action bottom sheets.
///
/// forui's FContextMenu covers menu items and haptics, but its highlight is a
/// hole in the barrier: an item half under a pinned header stays cut off, and
/// nothing can move it when neither side has room. Hence the own overlay; the
/// menu takes forui's popover surface, tappables, tokens and haptics.
///
/// ```dart
/// ContextMenuRegion(
///   label: title,
///   actions: () => [ContextMenuAction(...)],
///   builder: (context, open) => FTappable(
///     onLongPress: open,
///     child: ContextMenuTarget(child: tile),
///   ),
/// )
/// ```
library;

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';

class ContextMenuAction {
  const ContextMenuAction({
    required this.label,
    required this.icon,
    required this.onPress,
    this.detail,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPress;

  /// Current value, at the row's end.
  final String? detail;
  final bool destructive;
}

/// [actions] as forui menu items, for desktop popovers and right-click menus.
List<FItem> contextMenuItems(
  BuildContext context,
  List<ContextMenuAction> actions, {
  required VoidCallback close,
}) => [
  for (final action in actions)
    FItem(
      variant: action.destructive ? .destructive : .primary,
      prefix: Icon(action.icon),
      title: Text(action.label),
      subtitle: switch (action.detail) {
        final detail? => Text(
          detail,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        null => null,
      },
      onPress: () {
        close();
        action.onPress();
      },
    ),
];

/// Owns an item's menu; [builder] gets the callback that opens it, for the
/// long-press and its visible twin (⋯).
class ContextMenuRegion extends StatefulWidget {
  const ContextMenuRegion({
    super.key,
    required this.label,
    required this.actions,
    this.showLabel = false,
    required this.builder,
  });

  /// Heads the menu with [label], when the lifted part doesn't carry it.
  final bool showLabel;

  /// Spoken name of the menu: the item's title.
  final String label;

  /// Read when the menu opens.
  final List<ContextMenuAction> Function() actions;
  final Widget Function(BuildContext context, VoidCallback open) builder;

  @override
  State<ContextMenuRegion> createState() => _ContextMenuRegionState();
}

class _ContextMenuRegionState extends State<ContextMenuRegion> {
  _ContextMenuTargetState? _target;
  Offset? _press;
  bool _open = false;

  void _show() {
    if (_open) return;
    _open = true;
    unawaited(context.theme.hapticFeedback.mediumImpact());
    // Between frames the target may still be dirty; a snapshot needs it painted.
    WidgetsBinding.instance
      ..addPostFrameCallback((_) => _push())
      ..scheduleFrame();
  }

  Future<void> _push() async {
    final target = _target;
    final actions = mounted ? widget.actions() : const <ContextMenuAction>[];
    if (!mounted || target == null || !target.mounted || actions.isEmpty) {
      _open = false;
      return;
    }
    final navigator = Navigator.of(context, rootNavigator: true);
    // Navigator space, not global: the debug phone frame offsets the app.
    final space = navigator.overlay!.context.findRenderObject()! as RenderBox;
    final boundary = target._boundary;
    final press = _press;
    final route = _ContextMenuRoute(
      image: boundary.toImageSync(
        pixelRatio: MediaQuery.devicePixelRatioOf(context),
      ),
      picture: boundary.size,
      overhang: target.widget.overhang,
      item: MatrixUtils.transformRect(
        boundary.getTransformTo(space),
        target.widget.overhang.inflateRect(Offset.zero & boundary.size),
      ),
      press: press == null ? null : space.globalToLocal(press),
      radius: target.widget.borderRadius,
      background: target.widget.background ?? context.theme.colors.card,
      actions: actions,
      label: widget.label,
      showLabel: widget.showLabel,
      theme: context.theme,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      animate: !MediaQuery.disableAnimationsOf(context),
      onSettled: () {
        _open = false;
        if (target.mounted) target._setLifted(false);
      },
    );
    target._setLifted(true);
    final picked = navigator.push(route);
    // After the item is back in place: handlers navigate or raise a dialog.
    await route.completed;
    (await picked)?.onPress();
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (e) => _press = e.position,
    child: _RegionScope(
      region: this,
      child: Builder(builder: (context) => widget.builder(context, _show)),
    ),
  );
}

class _RegionScope extends InheritedWidget {
  const _RegionScope({required this.region, required super.child});

  final _ContextMenuRegionState region;

  @override
  bool updateShouldNotify(_RegionScope old) => region != old.region;
}

/// The part of a [ContextMenuRegion] that is lifted. Put it inside the
/// tappable, so a press animation isn't part of the picture.
class ContextMenuTarget extends StatefulWidget {
  const ContextMenuTarget({
    super.key,
    this.borderRadius,
    this.background,
    this.overhang = EdgeInsets.zero,
    required this.child,
  });

  /// The child's own corners; defaults to the theme's large radius.
  final BorderRadius? borderRadius;

  /// Behind children that have no surface; defaults to the card colour.
  final Color? background;

  /// Extra surface around the lifted picture, where the child's own padding
  /// stops at a neighbour (a row's ⋯).
  final EdgeInsets overhang;
  final Widget child;

  @override
  State<ContextMenuTarget> createState() => _ContextMenuTargetState();
}

class _ContextMenuTargetState extends State<ContextMenuTarget> {
  final _key = GlobalKey();
  _ContextMenuRegionState? _region;
  bool _lifted = false;

  RenderRepaintBoundary get _boundary =>
      _key.currentContext!.findRenderObject()! as RenderRepaintBoundary;

  void _setLifted(bool value) => setState(() => _lifted = value);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _region = context
        .dependOnInheritedWidgetOfExactType<_RegionScope>()
        ?.region;
    _region?._target = this;
  }

  @override
  void dispose() {
    if (_region?._target == this) _region?._target = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Opacity(
    // Its picture is up in the overlay.
    opacity: _lifted ? 0 : 1,
    child: RepaintBoundary(key: _key, child: widget.child),
  );
}

const _gap = 10.0;

/// Every menu is as wide, whatever its labels.
const _menuWidth = 256.0;

/// The lifted item grows a little, where there is room.
const _liftScale = 1.04;

/// Where the lifted item and its menu go.
@immutable
class ContextMenuPlacement {
  const ContextMenuPlacement({required this.item, required this.menu});

  final Rect item;
  final Rect menu;

  /// Corner or edge the menu grows from: the one facing the item.
  Alignment get origin {
    final toRight = menu.left > item.right;
    final toLeft = menu.right < item.left;
    final x = toRight || (!toLeft && (menu.left - item.left).abs() < 1)
        ? -1.0
        : toLeft || (menu.right - item.right).abs() < 1
        ? 1.0
        : 0.0;
    return Alignment(
      x,
      menu.top >= item.center.dy || toRight || toLeft ? -1 : 1,
    );
  }

  /// Tallest menu for [bounds]; the rest is kept for the item.
  static double maxMenuHeight(Rect bounds) => bounds.height * 0.65;

  /// In order of preference, all inside [bounds]:
  /// 1. item stays, menu below; 2. item stays, menu above;
  /// 3. too tall together: menu beside it, if a side has room (landscape);
  /// 4. item moves up (and shrinks if it must), menu below.
  ///
  /// The menu lines up with the item's edge on the side of [anchorX].
  static ContextMenuPlacement compute({
    required Rect bounds,
    required Rect item,
    required Size menu,
    required double anchorX,
  }) {
    final fitWidth = math.min(_liftScale, bounds.width / item.width);
    var size = item.size * fitWidth;

    if (size.height + _gap + menu.height > bounds.height) {
      final beside = size * math.min(1.0, bounds.height / size.height);
      final rect = _clamp(_centered(item.center, beside), bounds);
      final right = bounds.right - rect.right >= menu.width + _gap;
      final left = rect.left - bounds.left >= menu.width + _gap;
      if (right || left) {
        final onRight = right && (!left || anchorX <= bounds.center.dx);
        return ContextMenuPlacement(
          item: rect,
          menu: _clamp(
            Offset(
                  onRight ? rect.right + _gap : rect.left - _gap - menu.width,
                  rect.top,
                ) &
                menu,
            bounds,
          ),
        );
      }
      size *= (bounds.height - _gap - menu.height) / size.height;
    }

    var rect = _clamp(_centered(item.center, size), bounds);
    final double top;
    if (rect.bottom + _gap + menu.height <= bounds.bottom) {
      top = rect.bottom + _gap;
    } else if (rect.top - _gap - menu.height >= bounds.top) {
      top = rect.top - _gap - menu.height;
    } else {
      top = bounds.bottom - menu.height;
      rect = Offset(rect.left, top - _gap - size.height) & size;
    }
    final left = anchorX > bounds.center.dx
        ? rect.right - menu.width
        : rect.left;
    return ContextMenuPlacement(
      item: rect,
      menu: _clamp(Offset(left, top) & menu, bounds),
    );
  }

  static Rect _centered(Offset center, Size size) =>
      Rect.fromCenter(center: center, width: size.width, height: size.height);

  static Rect _clamp(Rect r, Rect bounds) =>
      Offset(
        r.left.clamp(
          bounds.left,
          math.max(bounds.left, bounds.right - r.width),
        ),
        r.top.clamp(bounds.top, math.max(bounds.top, bounds.bottom - r.height)),
      ) &
      r.size;
}

class _ContextMenuRoute extends PopupRoute<ContextMenuAction> {
  _ContextMenuRoute({
    required this.image,
    required this.picture,
    required this.overhang,
    required this.item,
    required this.press,
    required this.radius,
    required this.background,
    required this.actions,
    required this.label,
    required this.showLabel,
    required this.theme,
    required this.barrierLabel,
    required this.animate,
    required this.onSettled,
  });

  final ui.Image image;
  final Size picture;
  final EdgeInsets overhang;
  final Rect item;
  final Offset? press;
  final BorderRadius? radius;
  final Color background;
  final List<ContextMenuAction> actions;
  final String label;
  final bool showLabel;
  final FThemeData theme;
  final bool animate;

  /// The lifted surface, unpressed.
  Size get size => overhang.inflateSize(picture);

  /// The item can show itself again.
  final VoidCallback onSettled;

  ContextMenuPlacement? _placement;

  void pick(ContextMenuAction action) {
    if (!isCurrent) return;
    final haptics = theme.hapticFeedback;
    unawaited(
      action.destructive ? haptics.mediumImpact() : haptics.selectionClick(),
    );
    navigator?.pop(action);
  }

  @override
  final String barrierLabel;

  @override
  Color? get barrierColor => null;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration =>
      animate ? const Duration(milliseconds: 240) : Duration.zero;

  @override
  Duration get reverseTransitionDuration =>
      animate ? const Duration(milliseconds: 160) : Duration.zero;

  bool _settled = false;

  void _settle() {
    if (_settled) return;
    _settled = true;
    onSettled();
  }

  @override
  void install() {
    super.install();
    // Same frame the picture goes; dispose runs a frame later, which left a
    // hole in the page (a dark flash).
    animation!.addStatusListener((status) {
      if (status.isDismissed) _settle();
    });
  }

  @override
  void dispose() {
    _settle();
    image.dispose();
    super.dispose();
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final media = MediaQuery.of(context);
    final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    final style = theme.popoverMenuStyle;
    final inset = EdgeInsets.fromLTRB(
      math.max(media.viewPadding.left, media.viewInsets.left),
      math.max(media.viewPadding.top, media.viewInsets.top),
      math.max(media.viewPadding.right, media.viewInsets.right),
      math.max(media.viewPadding.bottom, media.viewInsets.bottom),
    );
    return FTheme(
      data: theme,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Taps outside belong to the route's barrier underneath.
          IgnorePointer(
            child: AnimatedBuilder(
              animation: curved,
              builder: (context, _) => BackdropFilter(
                filter: ui.ImageFilter.blur(
                  sigmaX: curved.value * 10,
                  sigmaY: curved.value * 10,
                  tileMode: TileMode.clamp,
                ),
                child: ColoredBox(
                  color: theme.colors.barrier.withValues(
                    alpha: theme.colors.barrier.a * curved.value * 0.6,
                  ),
                ),
              ),
            ),
          ),
          CustomMultiChildLayout(
            delegate: _MenuLayout(
              route: this,
              progress: curved,
              inset: inset + const EdgeInsets.all(_gap),
              // Grows with the text, or large type truncates every label.
              menuWidth: media.textScaler.scale(_menuWidth),
            ),
            children: [
              LayoutId(
                id: _Slot.item,
                child: IgnorePointer(
                  child: _Lifted(route: this, progress: curved),
                ),
              ),
              LayoutId(
                id: _Slot.menu,
                child: AnimatedBuilder(
                  animation: curved,
                  builder: (context, child) => Opacity(
                    opacity: curved.value,
                    child: Transform.scale(
                      scale: 0.8 + 0.2 * curved.value,
                      alignment: _placement?.origin ?? Alignment.topCenter,
                      child: child,
                    ),
                  ),
                  child: _Menu(route: this, style: style),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Lifted extends StatelessWidget {
  const _Lifted({required this.route, required this.progress});

  final _ContextMenuRoute route;
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    final radius =
        route.radius ??
        route.theme.style.borderRadius.lg.resolve(Directionality.of(context));
    return AnimatedBuilder(
      animation: progress,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: _shadow(progress.value),
        ),
        child: child,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(
          color: route.background,
          child: FittedBox(
            fit: BoxFit.fill,
            child: Padding(
              padding: route.overhang,
              child: SizedBox.fromSize(
                size: route.picture,
                child: RawImage(
                  image: route.image,
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.medium,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// forui tiles: equal one-line rows, a hairline between each. The destructive
/// ones sit on a surface of their own, split off by empty space: a coloured
/// band would add a tone that means nothing. Only red stands out.
class _Menu extends StatelessWidget {
  const _Menu({required this.route, required this.style});

  final _ContextMenuRoute route;
  final FPopoverMenuStyle style;

  @override
  Widget build(BuildContext context) {
    final colors = route.theme.colors;
    final safe = [
      for (final a in route.actions)
        if (!a.destructive) a,
    ];
    final risky = [
      for (final a in route.actions)
        if (a.destructive) a,
    ];
    final title = !route.showLabel
        ? null
        : Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Text(
              route.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: route.theme.typography.body.xs.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          );
    return Semantics(
      container: true,
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: route.label,
      // Unclipped, or the scroller cuts the shadows off; it only scrolls
      // when large text outgrows the screen.
      child: SingleChildScrollView(
        clipBehavior: Clip.none,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            if (safe.isNotEmpty) _surface(safe, title),
            if (risky.isNotEmpty) _surface(risky, safe.isEmpty ? title : null),
          ],
        ),
      ),
    );
  }

  Widget _surface(List<ContextMenuAction> actions, Widget? title) {
    final colors = route.theme.colors;
    final shape = RoundedSuperellipseBorder(
      borderRadius: route.theme.style.borderRadius.lg,
      side: BorderSide(color: colors.border),
    );
    return DecoratedBox(
      decoration: ShapeDecoration(shape: shape, shadows: _shadow(1)),
      child: Material(
        color: colors.card,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              title,
              ColoredBox(
                color: colors.border,
                child: const SizedBox(height: 1),
              ),
            ],
            _group(actions),
          ],
        ),
      ),
    );
  }

  Widget _group(List<ContextMenuAction> actions) => FTileGroup(
    // The surface above draws the shape.
    style: style.tileGroupStyle.copyWith(
      decoration: const .value(BoxDecoration()),
    ),
    divider: .full,
    physics: const NeverScrollableScrollPhysics(),
    children: [for (final action in actions) _tile(action)],
  );

  FTile _tile(ContextMenuAction action) {
    final theme = route.theme;
    final tone = action.destructive
        ? theme.colors.destructive
        : theme.colors.foreground;
    return FTile(
      variant: action.destructive ? .destructive : .primary,
      style: const .delta(
        contentStyle: .delta(
          unsuffixedPadding: .value(
            EdgeInsetsDirectional.fromSTEB(16, 15, 16, 15),
          ),
        ),
      ),
      prefix: Icon(action.icon, size: 18, color: tone),
      title: Text(
        action.label,
        style: theme.typography.body.sm.copyWith(
          color: tone,
          fontWeight: FontWeight.w500,
          height: 1.25,
        ),
      ),
      details: switch (action.detail) {
        final detail? => Text(
          detail,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.typography.body.xs.copyWith(
            color: theme.colors.mutedForeground,
          ),
        ),
        null => null,
      },
      onPress: () => route.pick(action),
    );
  }
}

List<BoxShadow> _shadow(double t) => [
  BoxShadow(
    color: Colors.black.withValues(alpha: 0.32 * t),
    blurRadius: 32,
    offset: const Offset(0, 12),
  ),
];

enum _Slot { item, menu }

class _MenuLayout extends MultiChildLayoutDelegate {
  _MenuLayout({
    required this.route,
    required this.progress,
    required this.inset,
    required this.menuWidth,
  }) : super(relayout: progress);

  final _ContextMenuRoute route;
  final Animation<double> progress;
  final EdgeInsets inset;
  final double menuWidth;

  @override
  void performLayout(Size size) {
    final bounds = inset.deflateRect(Offset.zero & size);
    final menu = layoutChild(
      _Slot.menu,
      BoxConstraints(
        minWidth: math.min(menuWidth, bounds.width),
        maxWidth: math.min(menuWidth, bounds.width),
        maxHeight: ContextMenuPlacement.maxMenuHeight(bounds),
      ),
    );
    final placement = ContextMenuPlacement.compute(
      bounds: bounds,
      // Unpressed size: the tappable's press shrink is only the start.
      item: Rect.fromCenter(
        center: route.item.center,
        width: route.size.width,
        height: route.size.height,
      ),
      menu: menu,
      anchorX: (route.press ?? route.item.center).dx,
    );
    route._placement = placement;
    final item = Rect.lerp(route.item, placement.item, progress.value)!;
    layoutChild(_Slot.item, BoxConstraints.tight(item.size));
    positionChild(_Slot.item, item.topLeft);
    positionChild(_Slot.menu, placement.menu.topLeft);
  }

  @override
  bool shouldRelayout(_MenuLayout old) =>
      route != old.route || inset != old.inset || progress != old.progress;
}
