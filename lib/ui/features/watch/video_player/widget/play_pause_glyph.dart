import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/animted_icon/morph/morph.dart';

/// Lucide play <-> pause as one morphing icon. The plain icon stands in until
/// the font outlines are read (cached after the first time).
class PlayPauseGlyph extends HookWidget {
  const PlayPauseGlyph({
    super.key,
    required this.playing,
    required this.size,
    this.color,
  });

  final bool playing;
  final double size;

  /// Null = the surrounding [IconTheme].
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final glyphs = useFuture(
      useMemoized(
        () => Future.wait([
          MorphGlyphs.icon(FLucideIcons.play),
          MorphGlyphs.icon(FLucideIcons.pause),
        ]),
      ),
    ).data;
    if (glyphs == null) {
      return Icon(
        playing ? FLucideIcons.pause : FLucideIcons.play,
        size: size,
        color: color,
      );
    }
    return MorphIcon(
      icon: glyphs[playing ? 1 : 0],
      size: size,
      color: color ?? IconTheme.of(context).color,
      spring: SpringPreset.snappy,
    );
  }
}
