/// The supported range of the download concurrency cap.
///
/// The cap is a 0..1 fraction wherever it is edited — the hub's preference
/// sheet and the settings page's slider — so both surfaces map through
/// these helpers and cannot drift apart about what a stop means.
library;

const int kMinDownloadSlots = 1;
const int kMaxDownloadSlots = 8;

/// The 0..1 position of [slots] in the supported range. Values outside it
/// clamp, so a cap stored by an older build still maps to the nearest stop.
double downloadSlotsFraction(int slots) =>
    (slots.clamp(kMinDownloadSlots, kMaxDownloadSlots) - kMinDownloadSlots) /
    (kMaxDownloadSlots - kMinDownloadSlots);

/// The slot count a 0..1 [fraction] maps to, clamped to the supported
/// range.
int downloadSlotsFromFraction(double fraction) =>
    (kMinDownloadSlots + (kMaxDownloadSlots - kMinDownloadSlots) * fraction)
        .round()
        .clamp(kMinDownloadSlots, kMaxDownloadSlots);

/// The fraction of every stop — the tick marks a slider draws to show
/// where the selectable values sit.
List<double> downloadSlotTickFractions() => [
  for (var slots = kMinDownloadSlots; slots <= kMaxDownloadSlots; slots++)
    downloadSlotsFraction(slots),
];
