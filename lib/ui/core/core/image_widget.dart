import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/download/local_page_loader.dart';
import 'package:extended_image/extended_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';

/// The local-chapter page scheme the reader shell generates for a downloaded
/// chapter: `local:<artifactPath>:<pageIndex>`. Pages live INSIDE the .cbz and
/// have no path of their own — [LocalPageLoader] streams the entry out.
final RegExp _localPageUri = RegExp(r'^local:(.*):(\d+)$');

/// Handle for an [ImageWidget]'s inner [ExtendedImage], captured from its
/// load-state stream. Pass it to [ImageWidget.controller], then call [retry]
/// to force a reload — e.g. from a retry button shown over the error child.
class ImageWidgetController {
  ExtendedImageState? _state;

  void _attach(ExtendedImageState state) => _state = state;

  /// Forces the image to reload, whether the last load succeeded or failed.
  void retry() => _state?.reLoadImage();
}

class ImageWidget extends StatelessWidget {
  /// Bumped when this widget's construction changes, so a live probe can tell
  /// whether the running binary actually carries the current code.
  static const int kImageWidgetRev = 7;

  const ImageWidget({
    super.key,
    this.imageUrl,
    this.width,
    this.height,
    this.fit,
    this.errChild = const Icon(FLucideIcons.cloudAlert),
    this.loadingChild = const Center(child: FCircularProgress()),
    this.loadingProgressBuilder,
    this.onCompletedSize,
    this.borderRadius = 10,
    this.clipBehavior = Clip.antiAlias,
    this.retries = 1,
    this.controller,
    this.fadeIn,
  }) : title = '';
  final String? imageUrl;
  final double? width;
  final double? height;
  final BoxFit? fit;
  final Widget errChild;
  final Widget loadingChild;

  /// Builds the loading state in place of [loadingChild].
  ///
  /// For NETWORK loads the fraction is real: bytes received / total bytes from
  /// the image stream's chunk events. For LOCAL pages there is no chunk
  /// stream, so the builder is invoked once with null — the point is the
  /// placeholder WIDGET it returns (the reader's full-page 2:3 reservation),
  /// which is why a local page must go through it too and not fall back to
  /// the small [loadingChild] spinner.
  final Widget Function(double? progress)? loadingProgressBuilder;

  /// Fired once the image has finished loading, with the decoded image's
  /// pixel dimensions — the reader uses it to reserve page height.
  final ValueChanged<Size>? onCompletedSize;
  final double borderRadius;
  final Clip clipBehavior;
  final String title;
  final int retries;

  /// Drives the inner [ExtendedImage] — see [ImageWidgetController.retry].
  final ImageWidgetController? controller;

  /// Fade a network-loaded image in over this (cache hits stay instant).
  final Duration? fadeIn;

  const ImageWidget.defaultErr({
    super.key,
    this.imageUrl,
    this.width,
    this.height,
    this.fit,
    this.loadingChild = const Center(child: FCircularProgress()),
    this.loadingProgressBuilder,
    this.onCompletedSize,
    this.borderRadius = 10,
    this.clipBehavior = Clip.antiAlias,
    this.retries = 1,
    this.controller,
    this.fadeIn,
    required this.title,
  }) : errChild = const Placeholder();

  Widget buildErrchild() {
    if (title.isEmpty) return errChild;
    return Container(
      decoration: BoxDecoration(
        color: Colors.red,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Center(
        child: Text(
          title,
          softWrap: true,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
        ),
      ),
    );
  }

  /// The shared load-state → widget mapping. A downloaded page and a network
  /// page get the same placeholder and the same error child through this.
  Widget? _loadState(ExtendedImageState state, {bool localPage = false}) {
    controller?._attach(state);
    switch (state.extendedImageLoadState) {
      case LoadState.loading:
        final builder = loadingProgressBuilder;
        // The load state REPLACES the image widget (the package returns it
        // only when the callback claims it), so the replacement has to
        // carry the image's OWN box: without the width and height the slot
        // collapsed to the spinner's size and the row's artwork column
        // vanished — a list of covers that showed NO covers while they
        // loaded (and forever, if the load failed).
        state.returnLoadStateChangedWidget = true;
        if (builder == null) return _sized(loadingChild);
        if (localPage) return _sized(builder(null));
        final event = state.loadingProgress;
        final expected = event?.expectedTotalBytes ?? 0;
        return _sized(
          builder(
            event == null || expected <= 0
                ? null
                : (event.cumulativeBytesLoaded / expected).clamp(0.0, 1.0),
          ),
        );
      case LoadState.completed:
        final pixels = state.extendedImageInfo?.image;
        if (pixels != null) {
          onCompletedSize?.call(
            Size(pixels.width.toDouble(), pixels.height.toDouble()),
          );
        }
        final fade = fadeIn;
        if (fade == null || state.wasSynchronouslyLoaded) return null;
        return TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: fade,
          curve: Curves.easeOut,
          builder: (_, t, child) => Opacity(opacity: t, child: child),
          child: state.completedWidget,
        );
      case LoadState.failed:
        state.returnLoadStateChangedWidget = true;
        return _sized(buildErrchild());
    }
  }

  /// The child in the image's own box (its width/height when given).
  Widget _sized(Widget child) {
    if (width == null && height == null) return child;
    return SizedBox(width: width, height: height, child: child);
  }

  @override
  Widget build(BuildContext context) {
    if (imageUrl?.isEmpty ?? true) return _sized(buildErrchild());

    // A downloaded chapter page is a memory image streamed out of the .cbz —
    // there is no file to point at, and it must not go through the proxy. It
    // rides the SAME ExtendedImage + _loadState path as the network branch.
    final page = _localPageUri.firstMatch(imageUrl!);
    if (page != null) {
      final index = int.tryParse(page.group(2)!);
      if (index != null) {
        return SizedBox(
          width: width,
          height: height,
          child: ExtendedImage(
            image: LocalPageLoader.instance.pageProvider(page.group(1)!, index),
            // The generic constructor defaults this to FALSE (unlike the
            // network/file ones), which silences loadStateChanged entirely —
            // no placeholder and a failed load painting black.
            enableLoadState: true,
            borderRadius: BorderRadius.circular(borderRadius),
            clipBehavior: clipBehavior,
            shape: BoxShape.rectangle,
            width: width,
            height: height,
            fit: fit,
            loadStateChanged: (state) => _loadState(state, localPage: true),
          ),
        );
      }
      logger.warning(
        'Local Image ${page.group(1)} not found use Network image instead ...',
      );
    }

    // The BOX around the image: extended_image reserves the width/height
    // only for its own painting, so a load-state replacement (the spinner,
    // the error child) collapsed to nothing and the row's artwork column
    // vanished. The SizedBox keeps the slot's footprint in every state.
    return SizedBox(
      width: width,
      height: height,
      child: ExtendedImage.network(
        MiruRequest.proxyUrl(imageUrl!).toString(),
        retries: retries,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: clipBehavior,
        shape: BoxShape.rectangle,
        width: width,
        height: height,
        fit: fit,
        // Only listen for chunks when someone consumes them; the listener makes
        // every chunk rebuild this widget.
        handleLoadingProgress: loadingProgressBuilder != null,
        loadStateChanged: (state) => _loadState(state),
      ),
    );
  }
}
