import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/watch_result.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';

enum WatchPipPhase {
  /// Under the finger, its page still there.
  pulled,

  /// On its own above the app.
  floating,

  /// Gliding back onto its page.
  returning,
}

/// A video that outlives its watch page in the floating window. Holds the
/// page's own providers, so going back finds the same player and place.
@immutable
class WatchPipSession {
  const WatchPipSession({
    required this.param,
    required this.result,
    required this.vidPr,
    required this.url,
    this.phase = WatchPipPhase.floating,
  });

  final WatchParams param;
  final WatchResult result;
  final VideoPlayerNotifierProvider vidPr;

  /// The episode playing; [param] names the one the page opened with.
  final String url;
  final WatchPipPhase phase;

  EpisodeNotifierProvider get epPr => episodeProvider(param);

  WatchPipSession at(WatchPipPhase phase) => WatchPipSession(
    param: param,
    result: result,
    vidPr: vidPr,
    url: url,
    phase: phase,
  );

  /// Whether opening [other] means this very video.
  bool matches(WatchParams other) {
    if (identical(other, param)) return true;
    final opened = other.epGroup
        ?.elementAtOrNull(other.selectedGroupIndex)
        ?.urls
        .elementAtOrNull(other.selectedEpisodeIndex)
        ?.url;
    return other.meta.packageName == param.meta.packageName &&
        other.detailUrl == param.detailUrl &&
        (opened ?? other.url) == url;
  }
}

/// The finger pulling the picture off its page, in global coordinates.
typedef WatchPipPull = ({Offset from, Offset to});

final watchPipProvider = NotifierProvider<WatchPip, WatchPipSession?>(
  WatchPip.new,
);

/// The one floating video. Its window ([WatchPipHost]) listens to the
/// session's providers, which is what keeps the player alive.
class WatchPip extends Notifier<WatchPipSession?> {
  /// Off band: it changes with every move of the finger.
  final pull = ValueNotifier<WatchPipPull?>(null);

  @override
  WatchPipSession? build() => null;

  /// A video plays on without its page.
  bool get active => state?.phase == WatchPipPhase.floating;

  void pullStart(WatchPipSession session, Offset from) {
    pull.value = (from: from, to: from);
    state = session.at(WatchPipPhase.pulled);
  }

  void pullTo(Offset to) {
    if (pull.value case final now?) pull.value = (from: now.from, to: to);
  }

  /// Let go; false = not far enough, back onto the page it goes.
  bool pullEnd(double velocity) {
    final now = pull.value;
    if (now == null || state?.phase != WatchPipPhase.pulled) return false;
    final far = now.to.dy - now.from.dy > 90;
    final floats = velocity > 500 || (far && velocity > -300);
    state = state!.at(
      floats ? WatchPipPhase.floating : WatchPipPhase.returning,
    );
    if (!floats) pull.value = null;
    return floats;
  }

  /// The pull ended without being let go: back onto the page.
  void dropPull(VideoPlayerNotifierProvider vidPr) {
    if (state?.phase != WatchPipPhase.pulled || state!.vidPr != vidPr) return;
    pull.value = null;
    state = state!.at(WatchPipPhase.returning);
  }

  /// The page is leaving: its video floats on.
  void float(WatchPipSession session) {
    if (active && state!.vidPr == session.vidPr) return;
    state = session;
  }

  /// The page is up and holds the player again.
  void giveBack() {
    pull.value = null;
    state = state?.at(WatchPipPhase.returning);
  }

  /// The window lies on the page's canvas again.
  void finish() {
    if (state?.phase == WatchPipPhase.returning) state = null;
  }

  /// Stops the video and keeps its place.
  void close() {
    final s = state;
    if (s == null) return;
    if (s.phase == WatchPipPhase.floating) {
      final playback = ref.read(s.vidPr);
      ref
          .read(s.epPr.notifier)
          .saveWatched(playback.position, playback.duration);
    }
    pull.value = null;
    state = null;
  }
}
