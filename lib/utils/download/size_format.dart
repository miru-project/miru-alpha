/// Human-readable sizes for download UI.
///
/// Downloads are shown in decimal units (1 MB = 1e6) because that is what a
/// phone's storage settings and the OS "Storage" screens use; a binary MB would
/// disagree with the number the user is trying to fit the file into.
library;

/// Formats [bytes] for display: `412 MB`, `1.2 GB`, `—` when unknown.
///
/// [approximate] prefixes `~`, which the caller sets when the backend derived
/// the figure from a bitrate rather than measuring a Content-Length. A size that
/// is a guess must never look exact.
String formatBytes(int bytes, {bool approximate = false}) {
  if (bytes <= 0) return '—';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var unit = 0;
  while (value >= 1000 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  // GB and TB keep one decimal at any magnitude: a 12.1 GB download shown
  // as "12 GB" is a different number from the one the user is checking
  // against their free space. MB and below are whole numbers, and anything
  // under ten keeps its decimal (1.2 GB is not 1 GB).
  final text = unit >= 3 || (value < 10 && unit > 0)
      ? value.toStringAsFixed(1)
      : value.round().toString();
  return '${approximate ? '~' : ''}$text ${units[unit]}';
}

/// Formats a downloaded/total pair as `248 / 396 MB`: the unit is written
/// once, after both numbers, so a progress line reads as one measurement
/// rather than two.
///
/// Both numbers are scaled to the same unit — a 2.4 MB / 1.2 GB pair is
/// nonsense to print, and the total is what the reader is judging the
/// download against.
String formatProgressBytes(int downloaded, int total) {
  if (total <= 0) return formatBytes(downloaded);
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = total.toDouble();
  var unit = 0;
  while (value >= 1000 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  // Scale the downloaded figure into the total's unit.
  final divisor = switch (unit) {
    0 => 1,
    1 => 1000,
    2 => 1000 * 1000,
    _ => 1000 * 1000 * 1000,
  };
  final downloadedValue = downloaded / divisor;
  // Same decimals as formatBytes: GB and TB keep one, MB and below are whole.
  final downloadedText = unit >= 3
      ? downloadedValue.toStringAsFixed(1)
      : downloadedValue.round().toString();
  final totalText = unit >= 3
      ? value.toStringAsFixed(1)
      : value.round().toString();
  return '$downloadedText / $totalText ${units[unit]}';
}
