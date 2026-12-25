import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/download/episode_batch_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_list.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_status.dart';

/// Bottom of the mobile detail page while a batch is being added, or when
/// some of it couldn't be. Else nothing.
class EpisodeBatchBar extends ConsumerWidget {
  const EpisodeBatchBar({super.key, required this.episodes});

  final EpisodeBatchList episodes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final provider = episodeBatchProvider(episodes.ref);
    final batch = ref.watch(provider);
    final notifier = ref.read(provider.notifier);
    final Widget? content = switch (batch) {
      EpisodeBatch(running: true) => EpisodeBatchProgress(
        batch: batch,
        onStop: () {
          context.theme.hapticFeedback.selectionClick();
          notifier.stop();
        },
      ),
      EpisodeBatch(:final failed) when failed.isNotEmpty => EpisodeBatchFailed(
        count: failed.length,
        onRetry: () {
          context.theme.hapticFeedback.mediumImpact();
          notifier.add(
            episodes.downloads(failed),
            quality: notifier.lastQuality,
          );
        },
        onDismiss: notifier.clearFailed,
      ),
      _ => null,
    };

    return AnimatedSize(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: content == null
          ? const SizedBox(width: double.infinity)
          : DecoratedBox(
              decoration: BoxDecoration(
                color: colors.card,
                border: Border(top: BorderSide(color: colors.border)),
              ),
              // Inside the surface: it runs on under the gesture bar.
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: content,
                ),
              ),
            ),
    );
  }
}
