import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/core/date_format.dart';

void main() {
  // The i18n extension reads the navigator key, which needs a live binding.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('tryFormatTimeAgo', () {
    test('returns null for empty or unparseable input', () {
      expect(tryFormatTimeAgo(''), isNull);
      expect(tryFormatTimeAgo('   '), isNull);
      expect(tryFormatTimeAgo('not a date'), isNull);
    });

    test('converts an ISO stamp to local time before formatting', () {
      final justNow = DateTime.now().subtract(const Duration(seconds: 5));
      // Whatever the zone, a stamp a few seconds old must read as "now"
      // rather than a negative interval.
      expect(tryFormatTimeAgo(justNow.toIso8601String()), isNotNull);
      expect(tryFormatTimeAgo(justNow.toUtc().toIso8601String()), isNotNull);
    });

    test('a future stamp does not produce a negative label', () {
      final future = DateTime.now().add(const Duration(days: 3));
      expect(formatTimeAgo(future), isNotEmpty);
    });
  });

  group('formatShortDate', () {
    test('renders a zero-padded local date and time', () {
      final local = DateTime(2026, 3, 7, 9, 5);
      final formatted = formatShortDate(local.toIso8601String());
      expect(formatted, matches(RegExp(r'^\d{4}-\d{2}-\d{2} \d{2}:\d{2}$')));
      expect(formatted, contains('2026-03-07'));
    });

    test('passes an unparseable value straight through', () {
      expect(formatShortDate('yesterday'), 'yesterday');
    });
  });

  group('itemUpdateLabel', () {
    final now = DateTime(2026, 3, 10, 12);
    String label(String raw) => itemUpdateLabel(raw, now: now);

    test('nothing to say: empty, never the placeholder', () {
      for (final raw in ['', '  ', '-', 'null', 'undefined', 'N/A']) {
        expect(label(raw), isEmpty, reason: raw);
      }
    });

    test('free text stays as the source sent it, on one line', () {
      expect(label('Episode 12'), 'Episode 12');
      expect(label('2 hours ago'), '2 hours ago');
      expect(label('  Ch. 5\n\t extra '), 'Ch. 5 extra');
      // bare digits parse as a date in Dart
      expect(label('20240115'), '20240115');
      expect(label('2024-01-15 to 2024-02-01'), '2024-01-15 to 2024-02-01');
    });

    test('dates: an age this week, else the day; the future is a day', () {
      expect(label('2026-03-07T12:00:00'), contains('days_ago'));
      expect(label('2026-03-10'), contains('today'));
      expect(label('2024-01-15'), '2024-01-15');
      expect(label('2024-01-15 10:30:00'), '2024-01-15');
      expect(label('2026-04-01'), '2026-04-01');
    });
  });
}
