import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';

/// The flat results grid sizes its cells from these numbers; a text block that
/// under-reports its height is what painted `BOTTOM OVERFLOWED BY 5 PIXELS`
/// across every result card.
void main() {
  group('DesktopResultCard geometry', () {
    test('cover is a 2:3 poster of the tile width', () {
      expect(DesktopResultCard.coverHeight(186), 279);
      expect(DesktopResultCard.coverHeight(175), closeTo(262.5, 0.001));
    });

    test('text block is padding + the reserved two-line title box', () {
      // 10 padding above + 34 reserved title + 10 below. The source name is
      // not repeated under the title (the cover badge names it).
      expect(DesktopResultCard.textBlockHeight, 54);
    });

    test('heightForWidth is cover + text block', () {
      expect(DesktopResultCard.heightForWidth(186), 279 + 54);
      expect(
        DesktopResultCard.heightForWidth(200),
        DesktopResultCard.coverHeight(200) + DesktopResultCard.textBlockHeight,
      );
    });

    test('rail height clears the card for the rail width', () {
      const rail = 186.0;
      expect(DesktopResultCard.heightForWidth(rail), greaterThan(320));
    });
  });
}
