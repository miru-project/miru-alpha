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
  });
}
