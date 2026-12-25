import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_button.dart';

/// forui's own touch thumb; its track also stops half a thumb from each end.
const double _kThumb = 25;

/// Closest two ticks may sit before they read as a dotted line.
const double _kTickGap = 14;

/// Pages that get a tick on a track [extent] long: every page while they fit,
/// then every 5th, 10th, ... so a tick always is a round page number.
List<int> scrubberTickPages(int totalPage, double extent) {
  if (totalPage < 2 || extent <= 0) return const [];
  final perPage = extent / (totalPage - 1);
  final step = const [
    1, 5, 10, 25, 50, 100, 250, 500, //
  ].firstWhere((s) => s * perPage >= _kTickGap, orElse: () => totalPage);
  return [for (var p = step; p <= totalPage; p += step) p];
}

/// Current page, [FSlider], total page.
///
/// The slider is a 0..1 fraction; [totalPage] remaps it to a one-based page
/// number so the widget is identical for a 3-page and a 300-page chapter.
///
/// The control is **lifted**, not managed: FORUI's `managedContinuous` only
/// reads its `initial` value once, so a managed slider keeps the page it was
/// built with and never follows the reader.
///
/// The thumb has two masters, in order: the FINGER while a drag is live (raw
/// fraction, so it never steps), and the reader's page at rest. On release the
/// raw fraction is dropped; `jumpTo` has already written the target page.
class ReaderPageScrubber extends HookWidget {
  const ReaderPageScrubber({
    super.key,
    required this.page,
    required this.totalPage,
    required this.episodeKey,
    required this.onScrub,
    this.reversed = false,
  });

  /// One-based.
  final int page;
  final int totalPage;

  /// Identity of the open chapter: a switch clears whatever drag state the
  /// previous chapter left behind.
  final String episodeKey;

  /// Scrubs to the zero-based page index.
  final ValueChanged<int> onScrub;

  /// Right-to-left reading: page one on the right, like the pages themselves.
  final bool reversed;

  @override
  Widget build(BuildContext context) {
    final scrubFraction = useState<double?>(null);
    useEffect(() {
      scrubFraction.value = null;
      return null;
    }, [episodeKey]);

    final colors = context.theme.colors;
    final span = totalPage <= 1 ? 0 : totalPage - 1;
    final pageFraction = span == 0 ? 1.0 : (page - 1) / span;
    final fraction = scrubFraction.value ?? pageFraction.clamp(0.0, 1.0);
    int indexOf(double value) => (value * span).round();
    final shownPage = scrubFraction.value == null
        ? page
        : indexOf(fraction) + 1;

    void scrubTo(double value) {
      final next = value.clamp(0.0, 1.0);
      final changed = indexOf(next) != shownPage - 1;
      scrubFraction.value = next;
      if (!changed) return;
      context.theme.hapticFeedback.selectionClick();
      onScrub(indexOf(next));
    }

    void release() => scrubFraction.value = null;

    final number = context.theme.typography.body.xs.copyWith(
      color: colors.foreground,
      fontWeight: FontWeight.w600,
    );
    // lighter than the page: mirrored, the two swap sides
    final total = number.copyWith(fontWeight: FontWeight.w400);

    return Row(
      textDirection: reversed ? TextDirection.rtl : TextDirection.ltr,
      children: [
        // room for the widest page number, so the slider does not shift; no
        // tabular figures: their slab "1" reads as another font
        Stack(
          alignment: AlignmentDirectional.centerEnd,
          children: [
            Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: Text(
                '0' * '$totalPage'.length,
                maxLines: 1,
                style: number,
              ),
            ),
            Text(
              '$shownPage',
              key: const ValueKey('scrub-page-label'),
              maxLines: 1,
              softWrap: false,
              style: number,
            ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              double fractionAt(double dx) {
                final value =
                    (dx - _kThumb / 2) / (constraints.maxWidth - _kThumb);
                return reversed ? 1 - value : value;
              }

              // forui clips the slider's hit box to its thumb (25); the rest
              // of the row's height answers here
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                excludeFromSemantics: true,
                onTapUp: (d) {
                  scrubTo(fractionAt(d.localPosition.dx));
                  release();
                },
                onHorizontalDragUpdate: (d) =>
                    scrubTo(fractionAt(d.localPosition.dx)),
                onHorizontalDragEnd: (_) => release(),
                onHorizontalDragCancel: release,
                child: SizedBox(
                  height: ReaderControlSize.touch,
                  child: Center(
                    child: FSlider(
                      layout: reversed ? .rtl : .ltr,
                      control: FSliderControl.liftedContinuous(
                        value: FSliderValue(max: fraction),
                        // one page per screen-reader step
                        stepPercentage: span == 0 ? 1 : 1 / span,
                        onChange: (value) => scrubTo(value.max),
                      ),
                      style: FSliderStyleDelta.delta(
                        thumbSize: _kThumb,
                        // scrubTo already ticks once per page
                        tickHapticFeedback: () async {},
                        markStyle: FSliderMarkStyleDelta.delta(
                          tickSize: 4,
                          tickColor: FVariantsValueDelta.delta([
                            FVariantValueDeltaOperation.all(colors.foreground),
                          ]),
                        ),
                        // stock muted track is invisible on the glass panel
                        inactiveColor: FVariantsValueDelta.delta([
                          FVariantValueDeltaOperation.all(
                            colors.foreground.withValues(alpha: 0.4),
                          ),
                        ]),
                      ),
                      marks: [
                        for (final page in scrubberTickPages(
                          totalPage,
                          constraints.maxWidth - _kThumb,
                        ))
                          FSliderMark(value: (page - 1) / span),
                      ],
                      onEnd: (_) => release(),
                      // forui's own style: inverted text on an inverted bubble
                      tooltipBuilder: (_, value) =>
                          Text('${indexOf(value) + 1}'),
                      // raw fractions otherwise: a screen reader says "0%"
                      semanticFormatterCallback: (value) =>
                          '${indexOf(value.max) + 1}',
                      semanticValueFormatterCallback: (value) =>
                          '${indexOf(value) + 1}',
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(width: 12),
        Text('$totalPage', maxLines: 1, softWrap: false, style: total),
      ],
    );
  }
}
