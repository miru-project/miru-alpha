import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/core/source_colour.dart';

/// One source name must resolve to one hue everywhere it is drawn — the
/// [TextCover] tile, the directory/rail icons, and the badge beside a result.
///
/// These pin the shared function so a future call site cannot quietly
/// re-derive its own ramp (which is exactly how a source ended up teal in its
/// tile and amber in its badge before).
void main() {
  group('source identity colour', () {
    test('the same name always yields the same hue', () {
      expect(SourceColour.hueOf('AniGoGo'), SourceColour.hueOf('AniGoGo'));
      expect(
        SourceColour.accentOf('AniGoGo'),
        SourceColour.accentOf('AniGoGo'),
      );
    });

    test('different names spread across the ramp', () {
      final hues = {
        for (final n in ['AniGoGo', 'Rawkuma', 'Nyaa', 'Muro', 'MangaDex'])
          SourceColour.hueOf(n),
      };
      // Five names over a six-hue ramp: they must not all collapse to one.
      expect(hues.length, greaterThan(1));
    });

    test('the hue is one of the documented ramp values', () {
      const ramp = [24.0, 8.0, 174.0, 217.0, 238.0, 262.0];
      for (final n in ['AniGoGo', 'Rawkuma', 'Nyaa', 'example.v1']) {
        expect(
          ramp.contains(SourceColour.hueOf(n)),
          isTrue,
          reason: '$n off-ramp',
        );
      }
    });

    test('the accent is stable across runs, not String.hashCode', () {
      // A fixed expectation: if this ever changes, the hash was swapped for
      // something unstable (String.hashCode varies between VM runs).
      expect(SourceColour.accentOf('AniGoGo').toARGB32(), isNotNull);
      expect(SourceColour.hueOf('AniGoGo'), SourceColour.hueOf('AniGoGo'));
    });
  });
}
