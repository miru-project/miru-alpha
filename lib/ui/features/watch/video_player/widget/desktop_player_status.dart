import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/play_pause_glyph.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Middle of the picture: loading, paused, or what went wrong.
class DesktopPlayerStatus extends ConsumerWidget {
  const DesktopPlayerStatus({super.key, required this.vidPr});

  final VideoPlayerNotifierProvider vidPr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // a quality or mirror switch brings a new controller
    ref.watch(vidPr.select((s) => s.playbackEpoch));
    final playing = ref.watch(vidPr.select((s) => s.isPlaying));
    final player = ref.read(vidPr.notifier);
    return ListenableBuilder(
      listenable: player.vidController,
      builder: (context, _) {
        final value = player.vidController.value;
        if (value.hasError) {
          return _Failed(
            reason: value.errorDescription,
            onRetry: () async {
              try {
                await player.changeVideoQuality(
                  player.vidController.dataSource,
                );
              } catch (_) {
                // still down: the card stays
              }
            },
          );
        }
        final loading = !value.isInitialized || value.isBuffering;
        // the click belongs to the picture
        return IgnorePointer(
          child: Stack(
            alignment: Alignment.center,
            children: [
              // late: a short seek shows none
              AnimatedOpacity(
                opacity: loading ? 1 : 0,
                duration: Duration(milliseconds: loading ? 500 : 120),
                curve: loading ? const Interval(.5, 1) : Curves.linear,
                child: TickerMode(
                  enabled: loading,
                  child: const _Disc(
                    child: FCircularProgress(
                      style: .delta(
                        iconStyle: .delta(size: 28, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
              _PlayDisc(shown: !loading && !playing, playing: playing),
            ],
          ),
        );
      },
    );
  }
}

/// Settles in on pause; on play the icon morphs first, then the disc leaves.
class _PlayDisc extends StatelessWidget {
  const _PlayDisc({required this.shown, required this.playing});

  final bool shown;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: shown ? 260 : 520);
    // leaving waits for the morph
    final curve = shown
        ? Curves.easeOutCubic
        : const Interval(.45, 1, curve: Curves.easeOut);
    return AnimatedScale(
      scale: shown ? 1 : 1.5,
      duration: duration,
      curve: curve,
      child: AnimatedOpacity(
        opacity: shown ? 1 : 0,
        duration: duration,
        curve: curve,
        child: _Disc(
          child: PlayPauseGlyph(
            playing: playing,
            size: 28,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Keeps white readable on a bright picture.
class _Disc extends StatelessWidget {
  const _Disc({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Color(0x99000000),
      shape: BoxShape.circle,
    ),
    child: Padding(padding: const EdgeInsets.all(18), child: child),
  );
}

class _Failed extends StatelessWidget {
  const _Failed({required this.reason, required this.onRetry});

  final String? reason;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final FThemeData(:colors, :typography) = context.theme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(FLucideIcons.circleAlert, size: 28, color: colors.destructive),
            const SizedBox(height: 12),
            Text(
              'watch.error_video_request'.i18n,
              style: typography.body.lg.copyWith(
                color: colors.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              reason ?? 'watch.error_video_hint'.i18n,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: typography.body.sm.copyWith(color: colors.mutedForeground),
            ),
            const SizedBox(height: 16),
            FButton(
              size: .sm,
              mainAxisSize: .min,
              prefix: const Icon(FLucideIcons.rotateCw),
              onPress: onRetry,
              child: Text('common.retry'.i18n),
            ),
          ],
        ),
      ),
    );
  }
}
