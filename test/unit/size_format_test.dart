import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/download/size_format.dart';

void main() {
  group('formatBytes', () {
    test('unknown is an em dash, never a fake zero', () {
      expect(formatBytes(0), '—');
      expect(formatBytes(-1), '—');
    });

    test('MB and up are whole numbers', () {
      expect(formatBytes(412000000), '412 MB');
      expect(formatBytes(1200000000), '1.2 GB');
    });

    test('a bitrate-derived size keeps its approximation mark', () {
      // A probed estimate must never read as a measured number.
      expect(formatBytes(412000000, approximate: true), '~412 MB');
    });

    test('a measured size has no mark', () {
      expect(formatBytes(384 * 1024, approximate: false), '393 KB');
    });

    test('bytes and KB keep a decimal below ten', () {
      expect(formatBytes(500), '500 B');
      expect(formatBytes(1500), '1.5 KB');
    });

    test('GB and TB keep one decimal at any magnitude', () {
      // A 12.1 GB download shown as "12 GB" is a different number from the
      // one the user is checking against their free space.
      expect(formatBytes(12100000000), '12.1 GB');
      expect(formatBytes(9100000000), '9.1 GB');
      expect(formatBytes(6400000000), '6.4 GB');
    });
  });

  group('formatProgressBytes', () {
    test('writes the unit once, after both numbers', () {
      expect(formatProgressBytes(248000000, 396000000), '248 / 396 MB');
    });

    test('scales both numbers to the unit of the total', () {
      expect(formatProgressBytes(1200000000, 4200000000), '1.2 / 4.2 GB');
    });

    test('a missing total falls back to the downloaded size', () {
      expect(formatProgressBytes(412000000, 0), '412 MB');
    });
  });
}
