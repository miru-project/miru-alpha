import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

/// Below this the viewer is only looking in: the saved place still stands,
/// and is still on offer.
const kLookingIn = Duration(minutes: 1);

/// Where to pick [row]'s episode up again; null when there is no place worth
/// going back to.
Duration? savedPlace(History? row) =>
    row == null || row.progress <= 10 || isHistoryFinished(row)
    ? null
    : Duration(seconds: row.progress);

/// Whether leaving at [position] would throw away what [row] says: a later
/// place, or that the episode is finished.
bool keepsSavedPlace(History? row, Duration position) =>
    row != null &&
    position < kLookingIn &&
    (isHistoryFinished(row) ||
        (row.progress > 10 && position.inSeconds < row.progress));
