import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;

/// The transfer rate of one running download, and how long it has left.
///
/// The backend's progress row carries the downloaded/total counts but no
/// speed and no ETA — there is no `speed` field on `DownloadProgress`. The
/// rate is therefore measured HERE, from the stream ticks the app already
/// receives: every tick says how many bytes (or segments) have landed, and
/// the ticks arrive with timestamps.
///
/// The measurement is deliberately conservative:
///
/// - It needs TWO ticks before it reports anything. A single tick carries no
///   rate, and a rate computed from one sample is noise.
/// - It uses an EMA over the recent samples rather than the last interval
///   alone, so one slow tick does not make the ETA jump around.
/// - A tick with NO progress change is not a sample: a stalled transfer
///   must not report a high rate from a stale counter.
/// - The very first tick after a task starts is a baseline, not a sample.
/// - The samples are forgotten when the task leaves the running state, so a
///   re-queued task never reports the old task's rate.
class DownloadRate {
  const DownloadRate({
    required this.bytesPerSecond,
    required this.secondsRemaining,
  });

  /// The measured rate, in bytes per second. Zero when it cannot be
  /// measured.
  final double bytesPerSecond;

  /// The estimated seconds left. Null when it cannot be estimated (no rate,
  /// or no known total).
  final int? secondsRemaining;

  static const DownloadRate unknown = DownloadRate(
    bytesPerSecond: 0,
    secondsRemaining: null,
  );

  bool get isKnown => bytesPerSecond > 0;
}

/// One task's rate history point.
class _DownloadRateSample {
  _DownloadRateSample(this.progress, this.at);

  /// The progress counter at the sample point. For a byte-counted task this
  /// is bytes; for an HLS task it is SEGMENTS (the backend counts segments —
  /// see the Go downloader's `Total: len(playList.Segments)`).
  final int progress;

  final DateTime at;

  /// The measured per-second rate, in progress units per second.
  double? rate;
}

/// Tracks the transfer rate of the running downloads.
///
/// The notifier feeds it every stream tick; the adapters read the result to
/// put a speed and an ETA on the progress line.
class DownloadRateTracker {
  /// The EMA smoothing factor. A lower factor weights the recent samples
  /// more, so the ETA tracks a change in speed without lagging far behind
  /// it.
  static const double _smoothing = 0.35;

  /// Samples older than this are dropped: a rate computed over a long
  /// window stops reflecting what is happening now.
  static const Duration _sampleWindow = Duration(seconds: 20);

  final Map<int, _DownloadRateSample> _last = {};
  final Map<int, List<_DownloadRateSample>> _history = {};

  /// Feeds one progress tick and returns the task's current rate.
  ///
  /// [progress] is the task's progress counter and [bytes] says whether it
  /// counts BYTES (a direct file) or SEGMENTS (an HLS stream). A segment
  /// rate is not a byte rate, so it is reported as such: the caller knows
  /// which unit it is looking at and formats the number accordingly.
  DownloadRate record({
    required int taskId,
    required int progress,
    required bool bytes,
    required bool running,
  }) {
    if (!running) {
      _forget(taskId);
      return DownloadRate.unknown;
    }

    final now = DateTime.now();
    final previous = _last[taskId];

    // The first tick is a baseline: there is nothing to compare it to.
    if (previous == null) {
      _last[taskId] = _DownloadRateSample(progress, now);
      _history[taskId] = [_DownloadRateSample(progress, now)];
      return DownloadRate.unknown;
    }

    // A tick with no progress change is not a sample: a stalled transfer
    // would otherwise report a rate of zero-and-then-high as the counter
    // catches up.
    if (progress == previous.progress) {
      _last[taskId] = _DownloadRateSample(progress, now);
      return _rateFor(taskId, bytes);
    }

    final elapsed = now.difference(previous.at).inMilliseconds / 1000.0;
    if (elapsed <= 0) return _rateFor(taskId, bytes);

    final unitsPerSecond = (progress - previous.progress) / elapsed;
    final history = _history.putIfAbsent(taskId, () => [])
      ..add(_DownloadRateSample(progress, now));
    history.removeWhere((s) => now.difference(s.at) > _sampleWindow);

    // An EMA over the recent samples: the last interval alone is too noisy
    // to print an ETA from.
    final previousRate = previous.rate;
    final smoothed = previousRate == null
        ? unitsPerSecond
        : previousRate * (1 - _smoothing) + unitsPerSecond * _smoothing;
    previous.rate = smoothed;
    _last[taskId] = previous;

    return _rateFor(taskId, bytes);
  }

  DownloadRate _rateFor(int taskId, bool bytes) {
    final sample = _last[taskId];
    if (sample == null) return DownloadRate.unknown;
    final rate = sample.rate;
    if (rate == null || rate <= 0) return DownloadRate.unknown;

    final total = _totals[taskId] ?? 0;
    final progress = sample.progress;
    final remaining = total - progress;
    int? secondsRemaining;
    if (total > 0 && remaining > 0) {
      secondsRemaining = (remaining / rate).ceil();
    }
    return DownloadRate(
      bytesPerSecond: bytes ? rate : 0,
      secondsRemaining: secondsRemaining,
    );
  }

  /// The known totals per task, so the ETA knows what it is aiming at.
  final Map<int, int> _totals = {};

  /// Records the task's total so the ETA can be computed.
  void setTotal(int taskId, int total) {
    if (total > 0) _totals[taskId] = total;
  }

  /// Forgets a task's history — it left the running state, or was removed.
  void _forget(int taskId) {
    _last.remove(taskId);
    _history.remove(taskId);
    _totals.remove(taskId);
  }
}

/// Formats a transfer rate for the progress line.
///
/// [bytes] says whether the rate is in bytes per second. A segment rate is
/// not a byte rate, so it is NOT printed as one — the HLS line shows its
/// own progress instead (the backend counts segments there).
String formatDownloadRate(double bytesPerSecond) {
  if (bytesPerSecond <= 0) return '';
  const units = ['B/s', 'KB/s', 'MB/s', 'GB/s'];
  var value = bytesPerSecond;
  var unit = 0;
  while (value >= 1000 && unit < units.length - 1) {
    value /= 1000;
    unit++;
  }
  final text = unit >= 2 ? value.toStringAsFixed(1) : value.round().toString();
  return '$text ${units[unit]}';
}

/// Formats an ETA for the progress line.
///
/// A time over an hour reads better in hours and minutes than as "3700s".
String formatDownloadEta(int seconds) {
  if (seconds <= 0) return '';
  if (seconds < 60) return '${seconds}s left';
  if (seconds < 3600) {
    final minutes = seconds ~/ 60;
    final rest = seconds % 60;
    return rest == 0 ? '${minutes}m left' : '${minutes}m ${rest}s left';
  }
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  return minutes == 0 ? '${hours}h left' : '${hours}h ${minutes}m left';
}

/// The state of a task as the UI reads it.
extension DownloadProgressStateX on proto.DownloadProgress {
  /// Whether the task is actively transferring.
  bool get isRunning =>
      status == proto.DownloadStatus.DOWNLOADING ||
      status == proto.DownloadStatus.CONVERTING;
}
