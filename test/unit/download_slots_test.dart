// The download concurrency cap has ONE supported range (1..8) that both
// editing surfaces map onto a 0..1 fraction — the hub's preference sheet
// and the settings page's slider. These tests pin the mapping contract:
// endpoints, clamping of a cap stored outside the range, and the tick
// positions the slider draws.
import 'package:flutter_test/flutter_test.dart';
import 'package:miru_alpha/utils/download/download_slots.dart';

void main() {
  test('the supported range is 1..8', () {
    expect(kMinDownloadSlots, 1);
    expect(kMaxDownloadSlots, 8);
  });

  group('downloadSlotsFraction', () {
    test('the range endpoints map to the track ends', () {
      expect(downloadSlotsFraction(kMinDownloadSlots), 0.0);
      expect(downloadSlotsFraction(kMaxDownloadSlots), 1.0);
    });

    test('an out-of-range stored cap clamps to the nearest stop', () {
      expect(downloadSlotsFraction(0), 0.0);
      expect(downloadSlotsFraction(32), 1.0);
    });

    test('every supported slot has its own fraction', () {
      final fractions = {
        for (var slots = kMinDownloadSlots; slots <= kMaxDownloadSlots; slots++)
          downloadSlotsFraction(slots),
      };
      expect(fractions.length, kMaxDownloadSlots - kMinDownloadSlots + 1);
    });
  });

  group('downloadSlotsFromFraction', () {
    test('every tick round-trips back to its slot', () {
      for (final fraction in downloadSlotTickFractions()) {
        final slots = downloadSlotsFromFraction(fraction);
        expect(downloadSlotsFraction(slots), closeTo(fraction, 1e-9));
      }
    });

    test('a fraction past the ends clamps into the range', () {
      expect(downloadSlotsFromFraction(-0.5), kMinDownloadSlots);
      expect(downloadSlotsFromFraction(1.5), kMaxDownloadSlots);
    });
  });

  group('downloadSlotTickFractions', () {
    test('one stop per supported slot, first to last', () {
      final ticks = downloadSlotTickFractions();
      expect(ticks.length, kMaxDownloadSlots - kMinDownloadSlots + 1);
      expect(ticks.first, 0.0);
      expect(ticks.last, 1.0);
    });

    test('the stops are evenly spaced across the track', () {
      final ticks = downloadSlotTickFractions();
      for (var i = 1; i < ticks.length; i++) {
        expect(
          ticks[i] - ticks[i - 1],
          closeTo(1 / (kMaxDownloadSlots - kMinDownloadSlots), 1e-9),
        );
      }
    });
  });
}
