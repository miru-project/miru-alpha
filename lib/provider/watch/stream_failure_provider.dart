import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/utils/watch/watch_failure.dart';
import 'package:video_player/video_player.dart';

/// Why the player's stream does not play; null while it does. Loading while
/// the server is asked.
final streamFailureProvider = FutureProvider.autoDispose
    .family<WatchFailure?, VideoPlayerNotifierProvider>((ref, vidPr) async {
      final error = ref.watch(vidPr.select((s) => s.playerError));
      if (error == null) return null;
      final player = ref.read(vidPr.notifier);
      final source = player.vidController;
      return diagnoseStream(
        source.dataSource,
        headers: player.streamHeaders,
        message: error,
        isFile: source.dataSourceType == DataSourceType.file,
      );
    });
