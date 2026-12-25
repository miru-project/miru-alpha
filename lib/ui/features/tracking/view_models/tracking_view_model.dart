import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:miru_alpha/data/services/trackers/tracker.dart';
import 'package:miru_alpha/domain/models/tracking.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'tracking_view_model.freezed.dart';
part 'tracking_view_model.g.dart';

/// What the page shows: one tracker, one kind of title on it, narrowed by
/// list and name.
@freezed
abstract class TrackingFilter with _$TrackingFilter {
  const TrackingFilter._();

  const factory TrackingFilter({
    required Tracker tracker,

    /// Last kind looked at, by tracker id.
    @Default({}) Map<String, TrackingMedia> picked,

    /// Null = every list.
    TrackingList? list,
    @Default('') String query,
  }) = _TrackingFilter;

  TrackingMedia get media => picked[tracker.id] ?? tracker.media.first;
}

@riverpod
class TrackingBrowse extends _$TrackingBrowse {
  @override
  TrackingFilter build() {
    final trackers = ref.watch(trackersProvider);
    final saved = MiruSettings.getSetting<String>(SettingKey.trackingService);
    return TrackingFilter(
      tracker:
          trackers.where((t) => t.id == saved).firstOrNull ?? trackers.first,
    );
  }

  void setTracker(Tracker tracker) {
    if (tracker.id == state.tracker.id) return;
    state = state.copyWith(tracker: tracker, list: null, query: '');
    MiruSettings.setSettingSync(SettingKey.trackingService, tracker.id);
  }

  void setMedia(TrackingMedia media) => state = state.copyWith(
    picked: {...state.picked, state.tracker.id: media},
    list: null,
  );

  void toggleList(TrackingList list) =>
      state = state.copyWith(list: state.list == list ? null : list);

  void setQuery(String query) => state = state.copyWith(query: query);

  void clear() => state = state.copyWith(list: null, query: '');
}

class TrackingBrowseResult {
  const TrackingBrowseResult({required this.sections, required this.counts});

  /// Non-empty lists in display order.
  final TrackingLists sections;

  /// Titles per list under the current query, whichever list is picked.
  final Map<TrackingList, int> counts;
}

TrackingBrowseResult browseTracking(
  TrackingLists lists, {
  TrackingList? list,
  String query = '',
}) {
  final words = query.toLowerCase().split(RegExp(r'\s+'))
    ..removeWhere((w) => w.isEmpty);
  // Every word, in any language's title: "re zero" finds Re:ゼロ.
  bool matches(DomainTrackingEntry e) {
    if (words.isEmpty) return true;
    final titles = [e.title, ...e.otherTitles].join('\n').toLowerCase();
    return words.every(titles.contains);
  }

  final matching = {
    for (final key in TrackingList.values)
      if (lists[key]?.isNotEmpty ?? false)
        key: [
          for (final e in lists[key]!)
            if (matches(e)) e,
        ],
  };
  return TrackingBrowseResult(
    counts: {
      for (final MapEntry(:key, :value) in matching.entries) key: value.length,
    },
    sections: {
      for (final MapEntry(:key, :value) in matching.entries)
        if (value.isNotEmpty && (list == null || list == key)) key: value,
    },
  );
}
