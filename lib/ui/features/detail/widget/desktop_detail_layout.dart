import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:miru_alpha/ui/features/detail/widget/desktop_detail_hero.dart';

/// Desktop detail frame shared by loaded page + skeleton (no reflow on swap).
/// Wide: hero over [main | sticky + side].
/// Compact: hero, main, sticky, side stacked; while [sticky] is still below
/// the viewport a floating [stickyBar] summary shows at the bottom, its
/// reveal callback scrolls to the in-flow section (bar then hides).
class DesktopDetailLayout extends HookWidget {
  const DesktopDetailLayout({
    super.key,
    required this.hero,
    required this.main,
    required this.side,
    this.sticky,
    this.stickyBar,
    this.controller,
  });

  final Widget Function(bool compact) hero;
  final Widget main;
  final Widget side;

  /// Side-column head (tracking), in flow in both layouts.
  final Widget? sticky;

  /// Compact-only floating summary of [sticky]; arg scrolls to [sticky].
  final Widget Function(VoidCallback reveal)? stickyBar;
  final ScrollController? controller;

  static const maxContentWidth = 1280.0;
  static const sideWidth = 320.0;
  static const compactBreakpoint = 1000.0;

  /// Bar shows until this much of the section's top is inside the viewport.
  static const _revealMargin = 24.0;
  static const _barBottom = 24.0;

  @override
  Widget build(BuildContext context) {
    final ownController = useScrollController();
    final scroll = controller ?? ownController;
    final viewportKey = useMemoized(GlobalKey.new);
    final stickyKey = useMemoized(GlobalKey.new);
    final pinned = useState(false);
    void reveal() {
      final ctx = stickyKey.currentContext;
      if (ctx == null) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.5,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    }

    final compactRef = useRef(false);

    void measure() {
      if (!context.mounted) return;
      final target = sticky == null || !compactRef.value
          ? null
          : stickyKey.currentContext?.findRenderObject() as RenderBox?;
      final viewport =
          viewportKey.currentContext?.findRenderObject() as RenderBox?;
      var next = false;
      if (target != null &&
          viewport != null &&
          target.attached &&
          target.hasSize &&
          viewport.hasSize) {
        final top = target.localToGlobal(Offset.zero, ancestor: viewport).dy;
        next = top > viewport.size.height - _revealMargin;
      }
      if (pinned.value != next) pinned.value = next;
    }

    useEffect(() {
      scroll.addListener(measure);
      return () => scroll.removeListener(measure);
    }, [scroll]);
    // re-measure after every layout (resize, content load, show-all)
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) => measure());
      return null;
    });

    return LayoutBuilder(
      builder: (context, constraints) {
        const g = DesktopDetailSpacing.gutter;
        final contentW = (constraints.maxWidth - 2 * g).clamp(
          0.0,
          maxContentWidth,
        );
        final compact = contentW < compactBreakpoint;
        compactRef.value = compact;
        final stickyChild = sticky;

        final content = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            hero(compact),
            const SizedBox(height: DesktopDetailSpacing.section),
            if (compact) ...[
              main,
              if (stickyChild != null) ...[
                const SizedBox(height: DesktopDetailSpacing.section),
                KeyedSubtree(key: stickyKey, child: stickyChild),
              ],
              const SizedBox(height: DesktopDetailSpacing.section),
              side,
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: main),
                  const SizedBox(width: DesktopDetailSpacing.section),
                  SizedBox(
                    width: sideWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (stickyChild != null) ...[
                          stickyChild,
                          const SizedBox(height: DesktopDetailSpacing.gutter),
                        ],
                        side,
                      ],
                    ),
                  ),
                ],
              ),
          ],
        );

        // expand: short content must not shrink-wrap (AnimatedSwitcher centers)
        return SizedBox.expand(
          key: viewportKey,
          child: Stack(
            children: [
              Positioned.fill(
                child: SingleChildScrollView(
                  controller: scroll,
                  padding: const EdgeInsets.fromLTRB(g, g, g, 48),
                  child: Center(
                    child: SizedBox(width: contentW, child: content),
                  ),
                ),
              ),
              if (compact && stickyBar != null)
                Positioned(
                  left: g,
                  right: g,
                  bottom: _barBottom,
                  child: IgnorePointer(
                    ignoring: !pinned.value,
                    child: AnimatedSlide(
                      offset: pinned.value ? Offset.zero : const Offset(0, 0.6),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      child: AnimatedOpacity(
                        opacity: pinned.value ? 1 : 0,
                        duration: const Duration(milliseconds: 180),
                        child: Center(child: stickyBar!(reveal)),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
