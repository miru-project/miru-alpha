import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/core/widget/small_badge.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_section_header.dart'
    show HomeChip;

/// Extension titles come from scraped pages and frequently carry HTML
/// entities (`&#39;`, `&amp;`, `&quot;`). Decode the common set before the
/// text hits a label — Text does not interpret entities.
String _unescapeTitle(String raw) => raw
    .replaceAll('&#39;', "'")
    .replaceAll('&#x27;', "'")
    .replaceAll('&apos;', "'")
    .replaceAll('&quot;', '"')
    .replaceAll('&amp;', '&')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>');

/// A badge that stays legible over arbitrary poster art: a dark translucent
/// container with a hairline border (NLM blueprint #4) instead of a bare
/// tinted chip that washes out on light covers.
class ScrimBadge extends StatelessWidget {
  const ScrimBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        // Near-opaque: the badge rides arbitrary poster art, and a bright
        // cover behind the label erodes legibility at 88% alpha.
        color: const Color(0xF2121212),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: const Color(0x26FFFFFF)),
      ),
      child: Text(
        label,
        style: context.theme.typography.body.sm.copyWith(
          color: const Color(0xFFFAFAFA),
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

/// Poster art is arbitrary and the type chip carries no glyph of its own, so
/// the label picks the same Lucide mark the home posters use.
IconData? _typeGlyph(String label) {
  final lower = label.toLowerCase();
  if (lower.startsWith('video') || lower.startsWith('bangumi')) {
    return FLucideIcons.play;
  }
  if (lower.startsWith('manga')) return FLucideIcons.bookOpen;
  if (lower.startsWith('novel') || lower.startsWith('fikushon')) {
    return FLucideIcons.bookMarked;
  }
  return null;
}

/// One result poster card: 2:3 cover, reserved 2-line title, source badge —
/// the approved prototype's card geometry (the shared MiruDesktopGridTile is
/// a squarer tile and squashes poster art).
class DesktopResultCard extends StatefulWidget {
  const DesktopResultCard({
    super.key,
    required this.title,
    required this.source,
    required this.cover,
    required this.onTap,
    this.typeLabel = '',
    this.sourceLabel = '',
    this.sourceAccent,
    this.onHoverChanged,
    this.width,
  });

  final double? width;
  final String title;
  final String source;
  final String? cover;
  final VoidCallback onTap;

  /// Media-type word shown in the poster's scrim badge (uppercased).
  final String typeLabel;

  /// The result's own source, drawn as a frosted source badge beside the type
  /// chip so a tile names its extension the way the home posters do. Empty
  /// hides the badge (the per-source rail already names its source once).
  final String sourceLabel;

  /// Tint for [sourceLabel]; a stable per-package hue at the call site.
  final Color? sourceAccent;

  /// Chains this tile's hover to the extension group's shared hover state, so
  /// the group's panel and trailing action track the pointer across the cards.
  final ValueChanged<bool>? onHoverChanged;

  /// Height of the 2:3 cover for a card of [forWidth].
  static double coverHeight(double forWidth) => forWidth * 1.5;

  /// Height of the text block below the cover: 10px padding above and below
  /// the reserved two-line title box.
  static const double textBlockHeight = 54;

  /// The exact height a card needs at [forWidth]. A slot shorter than this
  /// paints `BOTTOM OVERFLOWED BY N PIXELS` across the card.
  static double heightForWidth(double forWidth) =>
      coverHeight(forWidth) + textBlockHeight;

  @override
  State<DesktopResultCard> createState() => _DesktopResultCardState();
}

class _DesktopResultCardState extends State<DesktopResultCard> {
  /// Hover on THIS tile only — the second tier of the two the results page
  /// runs: the extension group tints its background first, and the tile under
  /// the pointer then lifts its own cover and brightens its outline.
  bool _hovered = false;

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    final card = MiruCard(
      clipBehavior: Clip.antiAlias,
      style: FCardStyleDelta.delta(
        decoration: .boxDelta(
          borderRadius: BorderRadius.circular(12),
          border: .all(
            color: _hovered
                ? colors.foreground.withValues(alpha: 0.32)
                : colors.border,
            width: 1,
          ),
        ),
      ),
      child: FTappable(
        onPress: widget.onTap,
        // FTappable owns a MouseRegion internally and it is OPAQUE: a wrapper
        // region around the card loses hover the moment the pointer crosses
        // onto a tile. Its own hook keeps the card's highlight continuous.
        //
        // Only the ENTER is chained to the group: an exit must not clear the
        // group's state, because moving from a card back into the panel's
        // empty area delivers the card's exit and the section's enter in one
        // batch, and a chained `false` wins that race — the group then stays
        // dark until the pointer leaves the panel entirely.
        onHoverChange: (hovered) {
          _setHovered(hovered);
          if (hovered) widget.onHoverChanged?.call(true);
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              // The tile's own hover tier: the cover zooms a touch and the
              // outline brightens, while the group keeps its background
              // tint. MiruCard's antiAlias clip keeps the zoom in frame.
              child: AnimatedScale(
                scale: _hovered ? 1.04 : 1,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ImageWidget(
                      imageUrl: widget.cover ?? '',
                      fit: BoxFit.cover,
                      borderRadius: 0,
                      errChild: ColoredBox(
                        color: colors.secondary,
                        child: Icon(
                          FLucideIcons.image,
                          size: 24,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                    // Same chip vocabulary as the home poster tiles: the
                    // frosted type chip (HomeChip) plus the source badge,
                    // which is what makes a result name its extension
                    // everywhere it appears.
                    //
                    // Inset matches the text block's 10px padding so the
                    // chips and the title below them share one column.
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Row(
                        children: [
                          if (widget.typeLabel.isNotEmpty)
                            HomeChip(
                              icon: _typeGlyph(widget.typeLabel),
                              label: widget.typeLabel,
                            ),
                          if (widget.sourceLabel.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            SmallBadge(
                              label: widget.sourceLabel,
                              onCover: true,
                              labelColor: widget.sourceAccent,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.center,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x00000000),
                            Color(0x99000000),
                            Color(0xF2000000),
                          ],
                          stops: [0.55, 0.85, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: SizedBox(
                // The title's line box is RESERVED at two lines so 1-line
                // and 2-line titles cut at the same height. The source name
                // is not repeated below: the cover's source badge already
                // names the extension, and a third "AniGoGo" under every
                // tile read as noise.
                height: 34,
                child: Text(
                  _unescapeTitle(widget.title),
                  style: typography.body.sm.copyWith(
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (widget.width != null) {
      return SizedBox(width: widget.width, child: card);
    }
    return card;
  }
}
