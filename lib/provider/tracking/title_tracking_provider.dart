import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';

/// One title at one tracker.
typedef TrackedTitle = ({String trackerId, TrackingMedia media, int mediaId});

/// The lists a title is on, for trackers with [Tracker.editableLists]. Asks
/// for this title alone, not for whole lists. Null while signed out.
final titleTrackingProvider = AsyncNotifierProvider.autoDispose
    .family<TitleTracking, TitleLists?, TrackedTitle>(TitleTracking.new);

class TitleTracking extends AsyncNotifier<TitleLists?> {
  TitleTracking(this.title);
  final TrackedTitle title;

  final _saving = <TrackingList>{};

  Tracker get _tracker =>
      ref.read(trackersProvider).firstWhere((t) => t.id == title.trackerId);

  @override
  Future<TitleLists?> build() async {
    final account = await ref.watch(
      trackerAccountProvider(title.trackerId).future,
    );
    return account == null
        ? null
        : _tracker.listsOf(account, title.media, title.mediaId);
  }

  /// Puts [entry] on [list] or takes it off; [TrackingList.rated] goes by the
  /// entry's score. Shown at once, taken back when refused; false then. A tap
  /// while the last one on that list is still being saved does nothing.
  Future<bool> setOnList(
    DomainTrackingEntry entry,
    TrackingList list, {
    required bool on,
  }) async {
    final TitleLists? before;
    try {
      // Tapped on the saved state, before the answer.
      before = state.value ?? await future;
    } catch (_) {
      return false;
    }
    if (!ref.mounted) return false;
    final account = ref.read(trackerAccountProvider(title.trackerId)).value;
    if (account == null || before == null) return false;
    if (!_saving.add(list)) return true;
    void apply(bool on, double? score) {
      final now = state.value;
      if (now == null) return;
      state = AsyncData((
        lists: {
          for (final l in now.lists)
            if (l != list) l,
          if (on) list,
        },
        score: list == TrackingList.rated ? score : now.score,
      ));
    }

    final link = ref.keepAlive();
    apply(on, on ? entry.score : null);
    try {
      await _tracker.setOnList(account, entry, list, on: on);
      // The tracking page, if open, shows it too.
      if (ref.mounted) {
        ref.invalidate(trackerLibraryProvider(title.trackerId, title.media));
      }
      return true;
    } catch (_) {
      if (ref.mounted) apply(before.lists.contains(list), before.score);
      return false;
    } finally {
      _saving.remove(list);
      link.close();
    }
  }
}
