import 'package:extended_image/extended_image.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton.dart';
import 'package:miru_alpha/ui/features/extension/widget/text_cover.dart';
import 'package:miru_alpha/utils/http/request.dart';

/// Poster slot, the same in every phase of the page: one widget, one image
/// provider, so the cover the skeleton loaded is still there on the swap.
///
/// Loading pulses, a missing cover is a quiet glyph. Never the source's icon:
/// blown up to poster size it reads as this title's artwork.
class DetailCover extends StatelessWidget {
  const DetailCover({
    super.key,
    required this.url,
    required this.width,
    required this.height,
    this.pending = false,
    this.wrap,
  });

  final String url;
  final double width;
  final double height;

  /// The detail is still on its way: no [url] yet means "loading", not "none".
  final bool pending;

  /// Around a real cover (the full-screen viewer); skipped without one.
  final Widget Function(Widget cover)? wrap;

  @override
  Widget build(BuildContext context) {
    final skeleton = DetailSkeleton(
      width: width,
      height: height,
      borderRadius: 0,
    );
    final image = ImageWidget(
      imageUrl: url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      fadeIn: const Duration(milliseconds: 200),
      loadingChild: skeleton,
      errChild: pending && url.isEmpty ? skeleton : const _NoCover(),
    );
    return Container(
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: context.theme.colors.border),
      ),
      child: url.isEmpty ? image : wrap?.call(image) ?? image,
    );
  }
}

class _NoCover extends StatelessWidget {
  const _NoCover();

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return ColoredBox(
      color: colors.muted,
      child: Center(
        child: Icon(
          FLucideIcons.image,
          size: 24,
          color: colors.mutedForeground,
        ),
      ),
    );
  }
}

/// The source's 16px mark beside its name; its initials until the icon is in.
class DetailSourceIcon extends StatelessWidget {
  const DetailSourceIcon({super.key, required this.meta});

  final ExtensionMeta meta;

  @override
  Widget build(BuildContext context) {
    final fallback = TextCover(
      seed: meta.name,
      size: 16,
      borderRadius: BorderRadius.circular(4),
    );
    final icon = meta.icon;
    if (icon == null || icon.isEmpty) return fallback;
    return ExtendedImage.network(
      MiruRequest.proxyUrl(icon).toString(),
      retries: 1,
      width: 16,
      height: 16,
      // Wide logos are cropped, not squashed.
      fit: BoxFit.cover,
      shape: BoxShape.rectangle,
      borderRadius: BorderRadius.circular(4),
      loadStateChanged: (state) =>
          state.extendedImageLoadState == LoadState.completed ? null : fallback,
    );
  }
}
