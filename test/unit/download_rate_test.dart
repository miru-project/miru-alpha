import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/download/download_rate.dart';

void main() {
  group('the rate tracker', () {
    test(
      'a single tick reports no rate — there is nothing to compare it to',
      () async {
        final tracker = DownloadRateTracker();
        final rate = tracker.record(
          taskId: 1,
          progress: 100,
          bytes: true,
          running: true,
        );
        expect(rate.isKnown, isFalse);
        expect(rate.bytesPerSecond, 0);
        expect(rate.secondsRemaining, isNull);
      },
    );

    test('two ticks measure the rate', () async {
      final tracker = DownloadRateTracker();
      tracker.record(taskId: 1, progress: 0, bytes: true, running: true);
      await Future<void>.delayed(const Duration(milliseconds: 40));
      final rate = tracker.record(
        taskId: 1,
        progress: 2000,
        bytes: true,
        running: true,
      );
      expect(rate.isKnown, isTrue);
      // 2000 bytes in ~40ms is ~50KB/s. The exact value depends on the
      // clock, so the assertion is a band, not an exact number.
      expect(rate.bytesPerSecond, greaterThan(10000));
    });

    test('a tick with no progress change is not a sample', () async {
      final tracker = DownloadRateTracker();
      tracker.record(taskId: 1, progress: 100, bytes: true, running: true);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      // No progress: a stalled transfer must not report a rate.
      final rate = tracker.record(
        taskId: 1,
        progress: 100,
        bytes: true,
        running: true,
      );
      expect(rate.isKnown, isFalse);
    });

    test('a task that stops running is forgotten', () async {
      final tracker = DownloadRateTracker();
      tracker.record(taskId: 1, progress: 0, bytes: true, running: true);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      tracker.record(taskId: 1, progress: 1000, bytes: true, running: true);
      final stopped = tracker.record(
        taskId: 1,
        progress: 1000,
        bytes: true,
        running: false,
      );
      expect(stopped.isKnown, isFalse);
      // The history is gone, so the next tick is a fresh baseline.
      final fresh = tracker.record(
        taskId: 1,
        progress: 2000,
        bytes: true,
        running: true,
      );
      expect(fresh.isKnown, isFalse);
    });

    test('the ETA needs a known total', () async {
      final tracker = DownloadRateTracker();
      tracker.record(taskId: 1, progress: 0, bytes: true, running: true);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final noTotal = tracker.record(
        taskId: 1,
        progress: 1000,
        bytes: true,
        running: true,
      );
      expect(noTotal.secondsRemaining, isNull);

      tracker.setTotal(1, 10000);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final withTotal = tracker.record(
        taskId: 1,
        progress: 2000,
        bytes: true,
        running: true,
      );
      expect(withTotal.secondsRemaining, isNotNull);
      expect(withTotal.secondsRemaining!, greaterThan(0));
    });

    test(
      'an HLS task reports no byte rate — its counter is segments',
      () async {
        final tracker = DownloadRateTracker();
        tracker.record(taskId: 1, progress: 0, bytes: false, running: true);
        await Future<void>.delayed(const Duration(milliseconds: 30));
        final rate = tracker.record(
          taskId: 1,
          progress: 100,
          bytes: false,
          running: true,
        );
        // The measurement exists, but it is not a BYTE rate, so it is not
        // published as one.
        expect(rate.bytesPerSecond, 0);
        expect(rate.isKnown, isFalse);
      },
    );
  });

  group('the formatters', () {
    test('the rate is scaled to a readable unit', () async {
      expect(formatDownloadRate(0), '');
      expect(formatDownloadRate(512), '512 B/s');
      expect(formatDownloadRate(2048), '2 KB/s');
      expect(formatDownloadRate(4.8 * 1000 * 1000), '4.8 MB/s');
    });

    test('the ETA reads in seconds, minutes or hours', () async {
      expect(formatDownloadEta(0), '');
      expect(formatDownloadEta(45), '45s left');
      expect(formatDownloadEta(60), '1m left');
      expect(formatDownloadEta(90), '1m 30s left');
      expect(formatDownloadEta(3600), '1h left');
      expect(formatDownloadEta(3900), '1h 5m left');
    });
  });
}
