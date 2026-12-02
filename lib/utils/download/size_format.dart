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
  // One decimal below ten in any unit (1.2 GB is not 1 GB), whole numbers
  // above (412 MB, not 412.4 MB).
  final text = value < 10 && unit > 0
      ? value.toStringAsFixed(1)
      : value.round().toString();
  return '${approximate ? '~' : ''}$text ${units[unit]}';
}
