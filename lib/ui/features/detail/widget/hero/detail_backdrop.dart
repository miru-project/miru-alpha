import 'dart:ui' as ui;

import 'package:extended_image/extended_image.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/utils/http/request.dart';

/// The cover, blurred, behind the hero, fading into the page: each title gets
/// its own colour. Kept faint enough for muted text on any artwork.
class DetailBackdrop extends StatelessWidget {
  const DetailBackdrop({super.key, required this.url, required this.child});

  final String url;
  final Widget child;

  /// Page colour over the artwork where it shows most. Text stays ≥ 4.5:1 on the worst
  /// cover: white in dark mode, black in light.
  static double veil(Brightness brightness) =>
      brightness == Brightness.dark ? 0.93 : 0.97;

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return child;
    final colors = context.theme.colors;
    final page = colors.background;
    return Stack(
      children: [
        Positioned.fill(
          child: ExcludeSemantics(
            child: RepaintBoundary(
              child: ClipRect(
                child: DecoratedBox(
                  position: DecorationPosition.foreground,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      // From the page and back to it: no edge under the header.
                      colors: [
                        page,
                        page.withValues(alpha: veil(colors.brightness)),
                        page,
                      ],
                      stops: const [0, 0.35, 1],
                    ),
                  ),
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                    child: ExtendedImage.network(
                      MiruRequest.proxyUrl(url).toString(),
                      retries: 1,
                      fit: BoxFit.cover,
                      // A smear: a thumbnail's worth of pixels will do.
                      cacheWidth: 96,
                      loadStateChanged: (state) =>
                          state.extendedImageLoadState == LoadState.completed
                          ? null
                          : const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
