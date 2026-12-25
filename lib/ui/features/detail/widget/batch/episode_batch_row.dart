import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_actions.dart';

/// One episode to tick; one that has a download says so instead.
class EpisodeBatchRow extends ConsumerWidget {
  const EpisodeBatchRow({
    super.key,
    required this.target,
    required this.name,
    required this.ticked,
    required this.onTap,
    required this.onHold,
  });

  final EpisodeDownloadTarget target;
  final String name;
  final bool ticked;
  final VoidCallback onTap;
  final VoidCallback onHold;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(episodeDownloadProvider(target.ref));
    final free = d.phase == EpisodeDownloadPhase.none;
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return Semantics(
      checked: free ? ticked : null,
      child: FTappable(
        style: .delta(
          motion: .delta(bounceTween: FTappableMotion.noBounceTween),
        ),
        behavior: HitTestBehavior.opaque,
        onPress: free ? onTap : null,
        onLongPress: free ? onHold : null,
        child: ColoredBox(
          color: colors.primaryInk.withValues(alpha: free && ticked ? 0.1 : 0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
            child: Row(
              spacing: 12,
              children: [
                // The row is the control; this only shows it.
                Icon(
                  ticked ? FLucideIcons.squareCheckBig : FLucideIcons.square,
                  size: 20,
                  color: !free
                      ? const Color(0x00000000)
                      : ticked
                      ? colors.primaryInk
                      : colors.mutedForeground,
                ),
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.sm.copyWith(
                      color: free ? colors.foreground : colors.mutedForeground,
                    ),
                  ),
                ),
                if (!free)
                  Text(
                    episodeDownloadLabel(d) ?? '',
                    style: typography.body.xs.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
