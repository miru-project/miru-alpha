import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart' show ExtensionType;
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/extension/widget/text_cover.dart';

/// A source's icon at [size]: its own image, else a seeded text cover with
/// the media-type glyph. One look for every list that names a source
/// (sidebar, search panel).
class ExtensionIcon extends StatelessWidget {
  const ExtensionIcon({super.key, required this.meta, this.size = 20});

  final ExtensionMeta meta;
  final double size;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(size / 5);
    return ClipRRect(
      borderRadius: radius,
      child: Container(
        width: size,
        height: size,
        color: context.theme.colors.muted,
        alignment: Alignment.center,
        child: ImageWidget(
          imageUrl: meta.icon,
          width: size,
          height: size,
          fit: BoxFit.cover,
          borderRadius: 0,
          errChild: TextCover(
            seed: meta.name,
            icon: extensionTypeIcon(meta.type),
            size: size,
            borderRadius: radius,
          ),
        ),
      ),
    );
  }
}

/// The glyph for a media type.
IconData extensionTypeIcon(ExtensionType type) => switch (type) {
  ExtensionType.bangumi => FLucideIcons.play,
  ExtensionType.manga => FLucideIcons.bookOpen,
  ExtensionType.fikushon => FLucideIcons.bookMarked,
  _ => FLucideIcons.package,
};
