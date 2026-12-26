import 'dart:async';

import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';
import 'package:miru_alpha/utils/watch/saved_place.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'epidsode_provider.g.dart';

class EpisodeNotifierState {
  final List<ExtensionEpisodeGroup> epGroup;
  final int selectedGroupIndex;
  final int selectedEpisodeIndex;
  final String name;
  final bool flag;
  EpisodeNotifierState({
    this.epGroup = const [],
    this.selectedGroupIndex = 0,
    this.name = '',
    this.flag = false,
    this.selectedEpisodeIndex = 0,
  });
  EpisodeNotifierState copyWith({
    List<ExtensionEpisodeGroup>? epGroup,
    String? name,
    bool? flag,
    int? selectedGroupIndex,
    int? selectedEpisodeIndex,
  }) {
    return EpisodeNotifierState(
      epGroup: epGroup ?? this.epGroup,
      flag: flag ?? this.flag,
      name: name ?? this.name,
      selectedGroupIndex: selectedGroupIndex ?? this.selectedGroupIndex,
      selectedEpisodeIndex: selectedEpisodeIndex ?? this.selectedEpisodeIndex,
    );
  }
}

@riverpod
class EpisodeNotifier extends _$EpisodeNotifier {
  late String imageUrl;
  late String package;
  late ExtensionType type;
  late String detailUrl;
  late EpisodeNotifierState _capturedState;
  late DetialProvider? detailPr;

  @override
  set state(EpisodeNotifierState value) {
    _capturedState = value;
    super.state = value;
  }

  @override
  EpisodeNotifierState build(WatchParams param) {
    imageUrl = param.detailImageUrl;
    package = param.meta.packageName;
    type = param.type;
    detailUrl = param.detailUrl;
    detailPr = param.detailPr;

    final initialState = EpisodeNotifierState(
      epGroup: param.epGroup ?? [],
      name: param.name,
      selectedGroupIndex: param.selectedGroupIndex,
      selectedEpisodeIndex: param.selectedEpisodeIndex,
    );
    _capturedState = initialState;

    return initialState;
  }

  /// The history row of the episode selected now.
  History? get savedRow {
    final s = _capturedState;
    final url = s.epGroup
        .elementAtOrNull(s.selectedGroupIndex)
        ?.urls
        .elementAtOrNull(s.selectedEpisodeIndex)
        ?.url;
    for (final row in ref.read(historyPageProvider).history) {
      if (row.package == package && row.url == url) return row;
    }
    return null;
  }

  /// Where the selected episode was left the time before: watching on, and
  /// saving that, does not move it.
  Duration? get resumePlace =>
      _placeBefore == null ? savedPlace(savedRow) : _placeBefore!.place;

  ({Duration? place})? _placeBefore;

  /// The viewer went back to [resumePlace]: past it there is nothing to offer.
  bool resumed = false;

  /// Saves where a video was left. A short look from the start leaves the
  /// saved place alone.
  void saveWatched(Duration position, Duration duration) {
    if (keepsSavedPlace(savedRow, position)) return;
    _placeBefore ??= (place: savedPlace(savedRow));
    saveHistory(
      progress: position.inSeconds,
      totalProgress: duration.inSeconds,
    );
  }

  /// Saves an explicit snapshot; no shared progress between watch sessions.
  void saveHistory({int progress = 0, int totalProgress = 1}) {
    unawaited(
      prepareHistorySave(progress: progress, totalProgress: totalProgress)(),
    );
  }

  /// Saves a history row for an explicit chapter, keeping its identity.
  ///
  /// The reader's own snapshot always names the CURRENTLY selected chapter, so
  /// a chain crossing needs this: the row must describe the chapter the reader
  /// entered (and, for a completion, the one it left), not whoever the episode
  /// notifier happens to be pointing at when the write lands.
  void saveHistoryFor({
    required int episodeIndex,
    required int progress,
    required int totalProgress,
  }) {
    unawaited(
      prepareHistorySave(
        progress: progress,
        totalProgress: totalProgress,
        episodeIndex: episodeIndex,
      )(),
    );
  }

  /// Captures dependencies while mounted for safe reader teardown.
  ///
  /// [progress] / [totalProgress] are clamped independently: the page count
  /// belongs to a chapter the reader may have already left, so it must not be
  /// clamped against the CURRENT chapter's total (a 19-page chapter reading
  /// "19 / 18" collapses to 18 and the completion marker is lost). A caller
  /// writing another chapter's completion therefore passes that chapter's own
  /// total and keeps its identity by passing [episodeIndex].
  Future<void> Function() prepareHistorySave({
    required int progress,
    required int totalProgress,
    int? episodeIndex,
  }) {
    final s = _capturedState;
    if (totalProgress <= 0 ||
        s.selectedGroupIndex < 0 ||
        s.selectedGroupIndex >= s.epGroup.length) {
      return () async {};
    }
    final episodes = s.epGroup[s.selectedGroupIndex].urls;
    final targetEpisode = episodeIndex ?? s.selectedEpisodeIndex;
    if (targetEpisode < 0 || targetEpisode >= episodes.length) {
      return () async {};
    }
    final ep = episodes[targetEpisode];
    final historyWriter = ref.read(historyPageProvider.notifier);
    final detail = detailPr;
    final detailWriter = detail == null ? null : ref.read(detail.notifier);
    final trackers = detail == null
        ? <proto.Tracker>[]
        : ref.read(detail).detailInfo?.trackers.toList() ?? <proto.Tracker>[];
    final history = History(
      title: s.name,
      package: package,
      type: type.name,
      episodeGroupId: s.selectedGroupIndex,
      episodeId: targetEpisode,
      progress: progress.clamp(0, totalProgress),
      cover: imageUrl,
      totalProgress: totalProgress,
      episodeTitle: ep.name,
      url: ep.url,
      detailUrl: detailUrl,
      date: DateTime.now(),
    );
    var saved = false;
    return () async {
      if (saved) return;
      saved = true;
      // Defer provider mutations beyond widget teardown.
      await Future<void>.value();
      try {
        history.date = DateTime.now();
        await historyWriter.addHistory(history);
        detailWriter?.putHistory(history);
      } catch (error, stack) {
        logger.severe('Failed to save watch history', error, stack);
        return;
      }

      // The tracker advance belongs to the chapter this row describes, not to
      // whoever is selected now: a late completion write for the chapter the
      // reader left must not advance the tracker past the one being read.
      if ((history.progress / history.totalProgress) >= 0.9) {
        if (trackers.isNotEmpty) {
          final newProgress = targetEpisode + 1;
          for (final t in trackers) {
            if (newProgress > t.progress) {
              if (t.provider == .TRACKER_PROVIDER_ANILIST) {
                try {
                  final mediaId = int.tryParse(t.trackerId);
                  if (mediaId != null) {
                    // The local tracker row can be stale (another device may
                    // have advanced the list): ask AniList for the live
                    // episode number and never push a smaller one over it.
                    final onlineProgress =
                        (await AniListProvider.getMediaList(mediaId))
                            .mediaListEntry
                            ?.progress ??
                        0;
                    if (newProgress <= onlineProgress) {
                      // Online is already at or beyond this episode — heal
                      // the stale local cache to it instead of updating.
                      if (t.progress < onlineProgress) {
                        await detailWriter?.keepTracker(
                          t.deepCopy()..progress = onlineProgress,
                        );
                      }
                      continue;
                    }
                    await AniListProvider.editList(
                      mediaId: mediaId,
                      progress: newProgress,
                      status: AniListProvider.stringToMediaListStatus(t.status),
                    );
                    await detailWriter?.keepTracker(
                      t.deepCopy()..progress = newProgress,
                    );
                  }
                } catch (error, stack) {
                  logger.warning('Failed to update tracking', error, stack);
                }
              }
            }
          }
        }
      }
    };
  }

  /// Set by an open video: saves its place while the episode it plays is
  /// still the selected one.
  void Function()? _beforeSwitch;

  /// Registers [save] for the episode switches to come; returns its removal.
  void Function() onBeforeSwitch(void Function() save) {
    _beforeSwitch = save;
    return () {
      if (_beforeSwitch == save) _beforeSwitch = null;
    };
  }

  void selectEpisode(int groupIndex, int episodeIndex) {
    if (groupIndex != _capturedState.selectedGroupIndex ||
        episodeIndex != _capturedState.selectedEpisodeIndex) {
      // once: a second switch before the next video is up has nothing to save
      final save = _beforeSwitch;
      _beforeSwitch = null;
      save?.call();
      _placeBefore = null;
      resumed = false;
    }
    state = state.copyWith(
      selectedGroupIndex: groupIndex,
      selectedEpisodeIndex: episodeIndex,
    );
    // Keep the captured state in step: prepareHistorySave bakes the episode
    // identity (url, episodeId, title) from it, so a stale capture writes
    // the new chapter's progress onto the previous chapter's history row.
    _capturedState = state;
  }

  void putInformation(
    ExtensionType type,
    String package,
    String imageUrl,
    String detailUrl,
  ) {
    this.package = package;
    this.type = type;
    this.imageUrl = imageUrl;
    this.detailUrl = detailUrl;
  }

  int get epLength => state.epGroup[state.selectedGroupIndex].urls.length;
  int get selectedIndex => state.selectedEpisodeIndex;
  int get selectedGroupIndex => state.selectedGroupIndex;
}
