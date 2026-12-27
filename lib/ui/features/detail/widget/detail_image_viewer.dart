import 'package:extended_image/extended_image.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/http/request.dart';

/// Shared by the poster and the viewer.
const kDetailCoverHero = 'detail-card';

/// Opens [coverUrl] full screen, over the page.
Future<void> showDetailImage(BuildContext context, String coverUrl) =>
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 250),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (_, animation, _) =>
            DetailImageViewer(coverUrl: coverUrl, animation: animation),
      ),
    );

/// Full-screen cover: pinch / wheel zooms, double-tap zooms at the finger,
/// a drag at 1x pulls it away, a tap closes.
class DetailImageViewer extends HookWidget {
  const DetailImageViewer({
    super.key,
    required this.coverUrl,
    required this.animation,
  });

  final String coverUrl;

  /// The route's own, for the shade.
  final Animation<double> animation;

  static const _doubleTapScale = 2.5;
  static const _dismissDistance = 100.0;
  static const _dismissVelocity = 700.0;

  @override
  Widget build(BuildContext context) {
    final view = useTransformationController();
    final pull = useValueNotifier(Offset.zero);
    final zoom = useAnimationController(
      duration: const Duration(milliseconds: 200),
    );
    final settle = useAnimationController(
      duration: const Duration(milliseconds: 200),
    );
    final zoomTween = useRef<Matrix4Tween?>(null);
    final settleFrom = useRef(Offset.zero);
    final pulling = useRef(false);
    final doubleTapAt = useRef(Offset.zero);

    useEffect(() {
      void onZoom() => view.value = zoomTween.value!.transform(
        Curves.easeOutCubic.transform(zoom.value),
      );
      void onSettle() => pull.value = Offset.lerp(
        settleFrom.value,
        Offset.zero,
        Curves.easeOutCubic.transform(settle.value),
      )!;
      zoom.addListener(onZoom);
      settle.addListener(onSettle);
      return () {
        zoom.removeListener(onZoom);
        settle.removeListener(onSettle);
      };
    }, [view, pull, zoom, settle]);

    bool zoomed() => view.value.getMaxScaleOnAxis() > 1.01;

    // Once only: a second tap must not pop the detail page.
    void close() {
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        Navigator.of(context).pop();
      }
    }

    void toggleZoom() {
      final target = Matrix4.identity();
      if (!zoomed()) {
        final box = context.findRenderObject()! as RenderBox;
        final at = box.globalToLocal(doubleTapAt.value);
        target
          ..translateByDouble(
            -at.dx * (_doubleTapScale - 1),
            -at.dy * (_doubleTapScale - 1),
            0,
            1,
          )
          ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1);
      }
      zoomTween.value = Matrix4Tween(begin: view.value.clone(), end: target);
      zoom.forward(from: 0);
    }

    void settleBack() {
      if (pull.value == Offset.zero) return;
      settleFrom.value = pull.value;
      settle.forward(from: 0);
    }

    void onStart(ScaleStartDetails details) {
      zoom.stop();
      settle.stop();
      pulling.value = details.pointerCount == 1 && !zoomed();
      if (!pulling.value) settleBack();
    }

    void onUpdate(ScaleUpdateDetails details) {
      if (pulling.value) pull.value += details.focalPointDelta;
    }

    void onEnd(ScaleEndDetails details) {
      if (!pulling.value) return;
      pulling.value = false;
      final dy = pull.value.dy;
      final vy = details.velocity.pixelsPerSecond.dy;
      final flung = vy.abs() > _dismissVelocity && vy.sign == dy.sign;
      // Fingers left: a pinch took over.
      if (details.pointerCount == 0 && (dy.abs() > _dismissDistance || flung)) {
        close();
      } else {
        settleBack();
      }
    }

    final art = Hero(
      tag: kDetailCoverHero,
      flightShuttleBuilder: (_, _, direction, from, to) => Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(10),
        child: direction == HeroFlightDirection.push ? to.widget : from.widget,
      ),
      child: Material(
        color: Colors.transparent,
        child: ExtendedImage.network(
          MiruRequest.proxyUrl(coverUrl).toString(),
          retries: 1,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          loadStateChanged: (state) {
            final image = state.extendedImageInfo?.image;
            if (state.extendedImageLoadState == LoadState.failed) {
              return const Center(child: Icon(FLucideIcons.cloudAlert));
            }
            if (image == null) return const Center(child: FCircularProgress());
            // Double-tap on the art only: around it a tap closes at once.
            return Center(
              child: AspectRatio(
                aspectRatio: image.width / image.height,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (!zoomed()) close();
                  },
                  onDoubleTapDown: (d) => doubleTapAt.value = d.globalPosition,
                  onDoubleTap: toggleZoom,
                  child: state.completedWidget,
                ),
              ),
            );
          },
        ),
      ),
    );

    final page = context.theme.colors.background;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: close,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ListenableBuilder(
            listenable: Listenable.merge([animation, pull]),
            builder: (_, _) {
              final away = (pull.value.dy.abs() / 400).clamp(0.0, 0.7);
              return ColoredBox(
                color: page.withValues(
                  alpha: 0.8 * animation.value * (1 - away),
                ),
              );
            },
          ),
          ValueListenableBuilder(
            valueListenable: pull,
            builder: (_, offset, child) =>
                Transform.translate(offset: offset, child: child),
            child: InteractiveViewer(
              transformationController: view,
              minScale: 1,
              maxScale: 4,
              clipBehavior: Clip.none,
              onInteractionStart: onStart,
              onInteractionUpdate: onUpdate,
              onInteractionEnd: onEnd,
              child: art,
            ),
          ),
        ],
      ),
    );
  }
}
