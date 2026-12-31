import 'dart:ui';

import 'package:easy_refresh/easy_refresh.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:smooth_sheets/smooth_sheets.dart';

class MiruScaffold extends StatefulHookConsumerWidget {
  const MiruScaffold.desktop({
    super.key,
    this.desktopBody,
    this.body,
    this.scrollController,
    this.snappingOffsets,
    this.onScrollChange,
    this.scrollThrottle = ScrollUpdateThrottle.none,
    this.headerHeight = 50,
    this.sliverHeaders = const [],
    this.slivers,
  }) : assert(desktopBody != null || body != null || slivers != null),
       mobileBody = null,
       snapSheet = const [],
       sheetController = null,
       childPad = true,
       resizeToAvoidBottomInset = false,
       contentWidth = null,
       onRefresh = null;

  const MiruScaffold.mobile({
    super.key,
    this.mobileBody,
    this.body,
    this.desktopBody,
    this.snapSheet = const [],
    this.sheetController,
    this.scrollController,
    this.headerHeight = 50,
    this.sliverHeaders = const [],
    this.snappingOffsets,
    this.childPad = true,
    this.resizeToAvoidBottomInset = false,
    this.onScrollChange,
    this.scrollThrottle = ScrollUpdateThrottle.none,
    this.slivers,
    this.onRefresh,
    this.contentWidth,
  }) : assert(mobileBody != null || body != null || slivers != null);

  final Widget? desktopBody;
  final Widget? mobileBody;
  final Widget? body;
  final List<Widget> snapSheet;
  final SheetController? sheetController;
  final double headerHeight;

  /// List of sliver persistent header delegates for animated/shrinkable headers
  final List<SliverPersistentHeaderDelegate> sliverHeaders;

  /// Content slivers injected directly into the CustomScrollView, replacing the
  /// default [body]. Use this to share the same scroll context as the headers
  /// so scrolling feels unified instead of nested.
  final List<Widget>? slivers;

  /// Snapping offsets for snap sheet mode
  final List<SheetOffset>? snappingOffsets;

  final bool childPad;
  final bool resizeToAvoidBottomInset;
  final ScrollController? scrollController;

  /// Callback for scroll position changes with normalized progress (0.0 to 1.0)
  /// Provides both raw offset and progress for dynamic header animations
  final void Function(double offset, double progress)? onScrollChange;

  /// Throttle level for scroll position updates to improve performance
  final ScrollUpdateThrottle scrollThrottle;

  /// When set, the mobile non-snapSheet scroll view is wrapped in an
  /// [EasyRefresh] with a Forui header, enabling pull-to-refresh.
  final Future<void> Function()? onRefresh;

  /// Widest the page's column gets, centred; the empty sides still scroll it.
  /// The title bar (first header) keeps the page's full width.
  final double? contentWidth;

  @override
  ConsumerState<MiruScaffold> createState() => _MiruScaffoldState();
}

class _MiruScaffoldState extends ConsumerState<MiruScaffold> {
  late ScrollController scrollController;
  late SheetController _sheetController;

  /// ValueNotifier for passive scroll position listening
  final ValueNotifier<double> _scrollPositionNotifier = ValueNotifier<double>(
    0,
  );

  /// Public getter for external scroll position listeners
  ValueListenable<double> get scrollPosition => _scrollPositionNotifier;

  double _nonSnapScrollOffset = 0;

  /// Whether this state created [scrollController] itself.
  ///
  /// A controller handed in through [MiruScaffold.scrollController] belongs to
  /// the caller, which typically listens to it and disposes it after this
  /// widget is gone. Disposing it here made any external controller unusable.
  bool _ownsScrollController = false;

  @override
  void dispose() {
    if (_ownsScrollController) {
      scrollController.dispose();
    }
    if (widget.sheetController == null) {
      _sheetController.dispose();
    }
    _scrollPositionNotifier.dispose();
    super.dispose();
  }

  @override
  void initState() {
    _ownsScrollController = widget.scrollController == null;
    scrollController = widget.scrollController ?? ScrollController();
    _sheetController = widget.sheetController ?? SheetController();
    super.initState();
  }

  List<SheetOffset> get _defaultSnappingOffsets => const [
    AbsoluteSheetOffset(190),
    ProportionalToViewportSheetOffset(0.5),
    ProportionalToViewportSheetOffset(1.0),
  ];

  Widget _buildSnapSheetMode(bool isMobileTitleOnTop) {
    final slivers = <Widget>[
      // Add all sliver headers wrapped in SliverPersistentHeader
      // Only include in slivers if not showing externally (when isMobileTitleOnTop is true)
      if (!isMobileTitleOnTop)
        ...widget.sliverHeaders.map(
          (delegate) =>
              SliverPersistentHeader(delegate: delegate, pinned: true),
        ),
      _buildGrabHandle(),
      const SliverToBoxAdapter(child: SizedBox(height: 10)),
      ..._buildSnapSheetItems(),
    ];

    return Stack(
      children: [
        _buildBodyBackground(),
        if (isMobileTitleOnTop && widget.sliverHeaders.isNotEmpty)
          _buildExternalSliverHeaders(),
        Positioned.fill(child: _buildSnapSheetContent(slivers: slivers)),
      ],
    );
  }

  Widget _buildExternalSliverHeaders() {
    return Padding(
      padding: const EdgeInsets.only(left: 8, right: 5),
      child: CustomScrollView(
        physics: const NeverScrollableScrollPhysics(),
        slivers: widget.sliverHeaders
            .map(
              (delegate) =>
                  SliverPersistentHeader(delegate: delegate, pinned: true),
            )
            .toList(),
      ),
    );
  }

  Widget _buildNonSnapSheetMode(BuildContext context) {
    final slivers = <Widget>[
      ...widget.sliverHeaders.map(
        (delegate) => SliverPersistentHeader(delegate: delegate, pinned: true),
      ),
    ];

    if (widget.slivers != null) {
      // Content provided as slivers shares the same CustomScrollView as the
      // headers, giving a single unified scroll context.
      slivers.addAll(widget.slivers!);
    } else {
      slivers.add(
        SliverFillRemaining(
          child: NotificationListener<ScrollNotification>(
            onNotification: _handleScrollNotification,
            child: widget.mobileBody ?? widget.body ?? const SizedBox.shrink(),
          ),
        ),
      );
    }

    final spare =
        MediaQuery.widthOf(context) - (widget.contentWidth ?? double.infinity);
    final scrollView = CustomScrollView(
      controller: scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: spare > 0
          ? [
              for (final (i, sliver) in slivers.indexed)
                i == 0 && widget.sliverHeaders.isNotEmpty
                    ? sliver
                    : SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: spare / 2),
                        sliver: sliver,
                      ),
            ]
          : slivers,
    );

    return FScaffold(
      childPad: widget.childPad,
      resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
      child: widget.onRefresh == null
          ? scrollView
          : EasyRefresh(
              header: const ForuiHeader(),
              // The page body can nest horizontal rails; they inherit this
              // EasyRefresh's physics and flip its reported axis to
              // horizontal, which would park the indicator in a left-edge
              // column. Only the vertical axis may drive refresh.
              triggerAxis: Axis.vertical,
              onRefresh: widget.onRefresh,
              child: scrollView,
            ),
    );
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    // A rail sliding sideways inside the page is not the page scrolling.
    if (notification.metrics.axis != Axis.vertical) return false;
    if (!notification.metrics.hasPixels) return false;
    final newOffset = notification.metrics.pixels;
    final delta = (newOffset - _nonSnapScrollOffset).abs();

    final threshold = switch (widget.scrollThrottle) {
      ScrollUpdateThrottle.none => 0.1,
      ScrollUpdateThrottle.low => 1.0,
      ScrollUpdateThrottle.medium => 2.0,
      ScrollUpdateThrottle.high => 4.0,
    };

    if (delta > threshold) {
      _nonSnapScrollOffset = newOffset;
      _scrollPositionNotifier.value = newOffset;
      if (widget.onScrollChange != null) {
        final maxExtent = widget.sliverHeaders.isNotEmpty
            ? widget.sliverHeaders.first.maxExtent
            : widget.headerHeight;
        final progress = (newOffset / maxExtent).clamp(0.0, 1.0);
        widget.onScrollChange!(newOffset, progress);
      }
    }
    return false;
  }

  Widget _buildSnapSheetContent({required List<Widget> slivers}) {
    final snaps = widget.snappingOffsets ?? _defaultSnappingOffsets;

    return SheetViewport(
      child: Sheet(
        controller: _sheetController,
        initialOffset: snaps.first,
        snapGrid: MultiSnapGrid(snaps: snaps),
        physics: const BouncingSheetPhysics(),
        child: SheetKeyboardDismissible(
          dismissBehavior: const DragDownSheetKeyboardDismissBehavior(),
          child: _buildSheetDecorated(
            child: NotificationListener<ScrollNotification>(
              onNotification: _handleScrollNotification,
              child: CustomScrollView(
                controller: scrollController,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const NeverScrollableScrollPhysics(),
                slivers: slivers,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBodyBackground() {
    return Positioned.fill(
      child: FScaffold(
        childPad: widget.childPad,
        resizeToAvoidBottomInset: widget.resizeToAvoidBottomInset,
        child: widget.mobileBody ?? widget.body ?? const SizedBox.shrink(),
      ),
    );
  }

  Widget _buildGrabHandle() {
    return const SliverToBoxAdapter(child: _GrabbingWidget());
  }

  List<Widget> _buildSnapSheetItems() {
    return widget.snapSheet.map((e) => SliverToBoxAdapter(child: e)).toList();
  }

  Widget _buildSheetDecorated({required Widget child}) {
    return Blur(
      blurDensity: 10,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
      child: MiruCard(
        style: .delta(
          decoration: .boxDelta(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
            color: context.theme.colors.background.withAlpha(150),
          ),
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
          child: BackdropFilter(
            filter: ImageFilter.compose(
              outer: ColorFilter.mode(
                context.theme.colors.barrier,
                BlendMode.srcOver,
              ),
              inner: ImageFilter.compose(
                outer: ColorFilter.mode(
                  context.theme.colors.primary.withAlpha(25),
                  BlendMode.srcOver,
                ),
                inner: ColorFilter.mode(
                  context.theme.colors.primary.withAlpha(25),
                  BlendMode.srcOver,
                ),
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobileTitleOnTop = ref.watch(
      applicationControllerProvider.select((value) => value.isMobileTitleOnTop),
    );
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    // The app's shell owns the TEXT STYLE: without a Material ancestor
    // every Text inherits the framework's fallback style (red text with a
    // YELLOW DOUBLE UNDERLINE) — forui's FButton/FCard set no
    // DefaultTextStyle of their own, so a page built from them rendered
    // with underlines under half its labels.
    return Material(
      type: MaterialType.transparency,
      child: PlatformWidget(
        mobileWidget: FTheme(
          data: ref.watch(applicationControllerProvider).themeData,
          child: Builder(
            builder: (context) => ColoredBox(
              color: context.theme.colors.background,
              child: _SafePage(
                child: PopScope(
                  canPop: bottomInset == 0,
                  onPopInvokedWithResult: (didPop, result) {
                    if (didPop) return;
                    if (bottomInset > 0) {
                      FocusManager.instance.primaryFocus?.unfocus();
                    }
                  },
                  child: SizedBox.expand(
                    child: Builder(
                      builder: (context) =>
                          widget.snapSheet.isNotEmpty && !isMobileTitleOnTop
                          ? _buildSnapSheetMode(isMobileTitleOnTop)
                          : _buildNonSnapSheetMode(context),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Desktop preset: re-apply the forui theme like the mobile branch
        // does. The Material above carries Material's own defaults, and the
        // app sets no Material ThemeData — so they're the LIGHT M3 palette
        // (#1D1B20 text and icons). Without this, every colourless Text and
        // bare Icon on a desktop page (settings dialog titles, repo table,
        // log / devtools icons) went dark-on-dark. Mobile is untouched.
        desktopWidget: FTheme(
          data: ref.watch(applicationControllerProvider).themeData,
          child: Builder(
            builder: (context) => IconTheme.merge(
              data: IconThemeData(color: context.theme.colors.foreground),
              child: _buildDesktopWidget(),
            ),
          ),
        ),
      ),
    );
  }

  // Composition: sliver headers + body/slivers in a CustomScrollView.
  // Mirrors the mobile non-snapSheet path so callers may pass content via
  // [slivers] (a list of slivers) instead of a box [body] on desktop too.
  Widget _buildDesktopWidget() {
    if (widget.desktopBody != null || widget.body != null) {
      return widget.desktopBody ?? widget.body!;
    }

    final slivers = <Widget>[
      ...widget.sliverHeaders.map(
        (delegate) => SliverPersistentHeader(delegate: delegate, pinned: true),
      ),
      if (widget.slivers != null)
        ...widget.slivers!
      else
        const SliverFillRemaining(child: SizedBox.shrink()),
    ];

    // On desktop, we don't use FScaffold when slivers are provided because
    // FScaffold expects a RenderBox child, but CustomScrollView with slivers
    // produces a RenderSliverPadding child which is incompatible.
    return CustomScrollView(
      controller: scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: slivers,
    );
  }
}

/// Pads the page by the safe area ([PaneMedia] sets a tablet's least) and tells
/// it the width that is left.
class _SafePage extends StatelessWidget {
  const _SafePage({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final safe = media.padding.copyWith(bottom: 0);
    return Padding(
      padding: safe,
      child: MediaQuery(
        data: media
            .copyWith(
              size: Size(media.size.width - safe.horizontal, media.size.height),
            )
            .removePadding(removeLeft: true, removeRight: true),
        child: child,
      ),
    );
  }
}

class _GrabbingWidget extends StatelessWidget {
  const _GrabbingWidget();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Container(
          margin: const EdgeInsets.symmetric(vertical: 15),
          width: 100,
          height: 7,
          decoration: BoxDecoration(
            color: Colors.grey,
            borderRadius: BorderRadius.circular(5),
          ),
        ),
      ],
    );
  }
}
