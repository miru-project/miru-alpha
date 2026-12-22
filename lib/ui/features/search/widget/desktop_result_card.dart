import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';

/// Scraped titles carry HTML entities; decode the common set.
String _unescapeTitle(String raw) => raw
    .replaceAll('&#39;', "'")
    .replaceAll('&#x27;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&quot;', '"')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>');

/// Result poster: borderless 2:3 cover (soft inner edge), reserved 2-line
/// title, optional source line (mixed-source views only).
/// Hover lifts the cover + shadow, press scales, focus rings the cover.
class DesktopResultCard extends StatelessWidget {
  const DesktopResultCard({
    super.key,
    required this.title,
    required this.cover,
    required this.onTap,
    this.sourceLabel = '',
    this.typeLabel = '',
    this.sourceAccent,
    this.subtitle = '',
    this.width,
    this.growWithText = false,
  });

  /// Text block follows the text scale; only for hosts that size to the card
  /// (fixed slots use [heightForWidth]).
  final bool growWithText;

  final double? width;
  final String title;
  final String? cover;
  final VoidCallback onTap;

  /// Source name for the meta line; empty hides the line (rails).
  final String sourceLabel;

  /// Media type appended to the meta line ("Miruro · Video").
  final String typeLabel;

  /// Source dot colour on the meta line.
  final Color? sourceAccent;

  /// Plain meta line (e.g. latest chapter) when there is no [sourceLabel].
  final String subtitle;

  static const double radius = 10;
  static const double _titleGap = 8;
  static const double _titleBox = 40;
  static const double _metaLine = 20;

  /// Height of the 2:3 cover for a card of [forWidth].
  static double coverHeight(double forWidth) => forWidth * 1.5;

  /// Gap + reserved two-line title box under the cover.
  static const double textBlockHeight = _titleGap + _titleBox;

  /// Text block plus the source line.
  static const double textBlockHeightWithMeta = textBlockHeight + _metaLine;

  /// Exact card height at [forWidth] (slot shorter → overflow).
  static double heightForWidth(double forWidth, {bool withMeta = false}) =>
      coverHeight(forWidth) +
      (withMeta ? textBlockHeightWithMeta : textBlockHeight);

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typo = context.theme.typography.body;
    final scale = growWithText
        ? MediaQuery.textScalerOf(context).scale(1)
        : 1.0;
    final hasMeta = sourceLabel.isNotEmpty || subtitle.isNotEmpty;
    final card = FTappable(
      onPress: onTap,
      semanticsLabel: _unescapeTitle(title),
      builder: (context, states, child) {
        final hovered = states.contains(FTappableVariant.hovered);
        final pressed = states.contains(FTappableVariant.pressed);
        final focused = states.contains(FTappableVariant.focused);
        return AnimatedScale(
          scale: pressed ? 0.98 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSlide(
                offset: hovered ? const Offset(0, -0.012) : Offset.zero,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    boxShadow: [
                      BoxShadow(
                        color: colors.foreground.withAlpha(hovered ? 40 : 0),
                        blurRadius: hovered ? 18 : 0,
                        offset: Offset(0, hovered ? 8 : 0),
                      ),
                    ],
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(
                      color: focused
                          ? colors.primary
                          : colors.foreground.withAlpha(20),
                      width: focused ? 2 : 1,
                    ),
                  ),
                  child: AspectRatio(
                    aspectRatio: 2 / 3,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(radius),
                      child: AnimatedScale(
                        scale: hovered ? 1.04 : 1,
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        child: ImageWidget(
                          imageUrl: cover ?? '',
                          fit: BoxFit.cover,
                          borderRadius: 0,
                          loadingChild: const SearchSkeletonBlock(radius: 0),
                          fadeIn: MediaQuery.disableAnimationsOf(context)
                              ? null
                              : const Duration(milliseconds: 200),
                          errChild: _CoverFallback(
                            title: _unescapeTitle(title),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: _titleGap),
              // reserved box; meta flows right under a 1-line title
              SizedBox(
                height: (_titleBox + (hasMeta ? _metaLine : 0)) * scale,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _unescapeTitle(title),
                      style: typo.sm.copyWith(
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                        color: colors.foreground,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (sourceLabel.isEmpty && subtitle.isNotEmpty)
                      SizedBox(
                        height: _metaLine * scale,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: typo.xs.copyWith(
                              color: colors.mutedForeground,
                            ),
                          ),
                        ),
                      )
                    else if (sourceLabel.isNotEmpty)
                      SizedBox(
                        height: _metaLine * scale,
                        child: Row(
                          children: [
                            Container(
                              width: 6,
                              height: 6,
                              decoration: BoxDecoration(
                                color: sourceAccent ?? colors.mutedForeground,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                typeLabel.isEmpty
                                    ? sourceLabel
                                    : '$sourceLabel · $typeLabel',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: typo.xs.copyWith(
                                  color: colors.mutedForeground,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
    return _FadeIn(
      child: width == null ? card : SizedBox(width: width, child: card),
    );
  }
}

/// Missing cover: muted tile with the title's initial.
class _CoverFallback extends StatelessWidget {
  const _CoverFallback({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final initial = title.trim().isEmpty
        ? '?'
        : title.trim().characters.first.toUpperCase();
    return ColoredBox(
      color: colors.secondary,
      child: Center(
        child: Text(
          initial,
          style: context.theme.typography.body.xl3.copyWith(
            fontWeight: FontWeight.w600,
            color: colors.mutedForeground,
          ),
        ),
      ),
    );
  }
}

/// One-shot fade + rise on first mount (results arriving).
class _FadeIn extends StatelessWidget {
  const _FadeIn({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 6),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Skeleton twin of [DesktopResultCard]: same cover / title / meta geometry.
class DesktopResultCardSkeleton extends StatelessWidget {
  const DesktopResultCardSkeleton({
    super.key,
    this.width,
    this.withMeta = false,
  });

  final double? width;
  final bool withMeta;

  @override
  Widget build(BuildContext context) {
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const AspectRatio(
          aspectRatio: 2 / 3,
          child: SearchSkeletonBlock(radius: DesktopResultCard.radius),
        ),
        const SizedBox(height: DesktopResultCard._titleGap + 3),
        const FractionallySizedBox(
          widthFactor: 0.9,
          child: SearchSkeletonBlock(height: 12),
        ),
        const SizedBox(height: 8),
        const FractionallySizedBox(
          widthFactor: 0.6,
          child: SearchSkeletonBlock(height: 12),
        ),
        const SizedBox(height: DesktopResultCard._titleBox - 32 - 3),
        if (withMeta)
          const SizedBox(
            height: DesktopResultCard._metaLine,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: 0.45,
                child: SearchSkeletonBlock(height: 10),
              ),
            ),
          ),
      ],
    );
    return width == null ? body : SizedBox(width: width, child: body);
  }
}

/// One synced pulse for every skeleton block below it. Ticks only while a
/// block is mounted; static under reduce-motion.
class SearchSkeletonPulse extends HookWidget {
  const SearchSkeletonPulse({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ctrl = useAnimationController(
      duration: const Duration(milliseconds: 1400),
      initialValue: 0.5,
    );
    final still = MediaQuery.disableAnimationsOf(context);
    final hub = useMemoized(() => _PulseHub(ctrl));
    hub.still = still;
    useEffect(() {
      hub.sync();
      return null;
    }, [still]);
    return _PulseScope(hub: hub, child: child);
  }
}

/// Ref-counted ticker: runs while any block uses it.
class _PulseHub {
  _PulseHub(this.ctrl);
  final AnimationController ctrl;
  bool still = false;
  int _users = 0;

  void attach() {
    _users++;
    sync();
  }

  void detach() {
    _users--;
    sync();
  }

  void sync() {
    final run = _users > 0 && !still;
    if (run && !ctrl.isAnimating) {
      ctrl.repeat(reverse: true);
    } else if (!run && ctrl.isAnimating) {
      ctrl
        ..stop()
        ..value = 0.5;
    }
  }
}

class _PulseScope extends InheritedWidget {
  const _PulseScope({required this.hub, required super.child});
  final _PulseHub hub;

  static _PulseHub? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PulseScope>()?.hub;

  @override
  bool updateShouldNotify(_PulseScope old) => old.hub != hub;
}

/// Pulsing placeholder block; synced under a [SearchSkeletonPulse]. Tint is
/// foreground alpha over the page, so it reads in light and dark alike.
class SearchSkeletonBlock extends StatefulWidget {
  const SearchSkeletonBlock({super.key, this.height, this.radius = 4});

  final double? height;
  final double radius;

  @override
  State<SearchSkeletonBlock> createState() => _SearchSkeletonBlockState();
}

class _SearchSkeletonBlockState extends State<SearchSkeletonBlock> {
  _PulseHub? _hub;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final hub = _PulseScope.of(context);
    if (hub != _hub) {
      _hub?.detach();
      _hub = hub?..attach();
    }
  }

  @override
  void dispose() {
    _hub?.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final anim = _hub?.ctrl ?? const AlwaysStoppedAnimation(0.5);
    // Container sizing: fill bounded space, collapse when unbounded
    return SizedBox(
      height: widget.height,
      child: LimitedBox(
        maxWidth: 0,
        maxHeight: 0,
        child: CustomPaint(
          size: Size.infinite,
          painter: _BlockPainter(
            anim: anim,
            color: context.theme.colors.foreground,
            radius: widget.radius,
          ),
        ),
      ),
    );
  }
}

/// Repaint-only pulse (no rebuild per frame).
class _BlockPainter extends CustomPainter {
  _BlockPainter({required this.anim, required this.color, required this.radius})
    : super(repaint: anim);

  final Animation<double> anim;
  final Color color;
  final double radius;

  /// Foreground alpha range of the pulse.
  static const double _lo = 0.045, _hi = 0.09;

  @override
  void paint(Canvas canvas, Size size) {
    final t = Curves.easeInOut.transform(anim.value);
    final paint = Paint()
      ..color = color.withValues(alpha: _lo + (_hi - _lo) * t);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_BlockPainter old) =>
      old.anim != anim || old.color != color || old.radius != radius;
}
