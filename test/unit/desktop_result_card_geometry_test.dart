import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';

/// Rails and the flat grid size their slots from these numbers; a text block
/// that under-reports its height paints `BOTTOM OVERFLOWED` across the card.
void main() {
  group('DesktopResultCard geometry', () {
    test('cover is a 2:3 poster of the tile width', () {
      expect(DesktopResultCard.coverHeight(186), 279);
      expect(DesktopResultCard.coverHeight(175), closeTo(262.5, 0.001));
    });

    test('text block is the title gap + reserved two-line title box', () {
      expect(DesktopResultCard.textBlockHeight, 48);
      expect(DesktopResultCard.textBlockHeightWithMeta, 68);
    });

    test('heightForWidth is cover + text block (+ meta line)', () {
      expect(DesktopResultCard.heightForWidth(186), 279 + 48);
      expect(DesktopResultCard.heightForWidth(186, withMeta: true), 279 + 68);
    });
  });
}
