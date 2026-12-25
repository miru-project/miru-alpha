import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_track_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/core/widget/wheel_picker.dart';
import 'package:miru_alpha/ui/core/widget/wheel_sheet.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_score_sheet.dart';
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

class AnilistProgressPage extends HookConsumerWidget {
  final AnilistProgressParam param;
  const AnilistProgressPage({super.key, required this.param});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(anilistTrackPageProvider(param.mediaId));
    final notifier = ref.read(anilistTrackPageProvider(param.mediaId).notifier);

    Future<void> saveProgress() async {
      final success = await notifier.saveProgress(
        detailUrl: param.detailUrl,
        package: param.package,
        title: state.media?.title.userPreferred ?? 'common.unknown'.i18n,
      );
      if (context.mounted) {
        showSimpleToast(
          success
              ? 'tracking.anilist.progress_saved'.i18n
              : 'tracking.anilist.progress_save_failed'.i18n,
        );
        if (success) {
          if (param.detailPr != null) {
            ref
                .read(param.detailPr!.notifier)
                .fetchDetailInfo(param.package, param.detailUrl);
          }
          context.pop(true);
        }
      }
    }

    Future<void> unlinkTracker() async {
      final success = await notifier.unlinkTracker(
        detailUrl: param.detailUrl,
        package: param.package,
      );
      if (context.mounted) {
        showSimpleToast(
          success
              ? 'tracking.anilist.tracker_unlinked'.i18n
              : 'tracking.anilist.tracker_unlink_failed'.i18n,
        );
        if (success) {
          if (param.detailPr != null) {
            ref
                .read(param.detailPr!.notifier)
                .fetchDetailInfo(param.package, param.detailUrl);
          }
          context.pop(true);
        }
      }
    }

    Future<void> showDeleteConfirmation() async {
      showMiruDialog(
        context: context,
        title: Text('common.warning'.i18n),
        body: Text(
          'tracking.anilist.delete_warning'.i18n.replaceAll(
            '{provider}',
            'AniList',
          ),
        ),
        actions: [
          FButton(
            variant: .destructive,
            onPress: () async {
              Navigator.of(context).pop();
              final success = await notifier.deleteEntry(
                detailUrl: param.detailUrl,
                package: param.package,
              );
              if (context.mounted) {
                showSimpleToast(
                  success
                      ? 'tracking.anilist.entry_deleted'.i18n
                      : 'tracking.anilist.entry_delete_failed'.i18n,
                );
                if (success) {
                  if (param.detailPr != null) {
                    ref
                        .read(param.detailPr!.notifier)
                        .fetchDetailInfo(param.package, param.detailUrl);
                  }
                  context.pop(true);
                }
              }
            },
            child: Text('common.delete'.i18n),
          ),
          FButton(
            variant: .ghost,
            onPress: () => Navigator.of(context).pop(),
            child: Text('common.cancel'.i18n),
          ),
        ],
      );
    }

    // "Done", not "Save": Save Progress on the page does that.
    final done = 'common.done'.i18n;
    final type = state.media?.type == 'MANGA'
        ? AnilistType.manga
        : AnilistType.anime;

    Future<void> pickStatus() async {
      const all = AnilistMediaListStatus.values;
      final i = await showWheelSheet(
        context,
        title: 'common.status'.i18n,
        initial: all.indexOf(state.status),
        action: done,
        column: WheelColumn.texts([
          for (final s in all)
            AniListProvider.mediaListStatusToTranslate(s, type),
        ], label: 'common.status'.i18n),
      );
      if (i != null && context.mounted) notifier.setStatus(all[i]);
    }

    Future<void> pickProgress() async {
      final n = await showNumberWheelSheet(
        context,
        title: 'tracking.anilist.progress'.i18n,
        initial: state.progress,
        max: state.media?.episodes ?? state.media?.chapters,
        action: done,
      );
      if (n != null && context.mounted) notifier.setProgress(n);
    }

    Future<void> pickScore() async {
      final score = await showTrackerScoreSheet(
        context,
        initial: state.score,
        action: done,
      );
      if (score != null && context.mounted) notifier.setScore(score);
    }

    return MiruScaffold.mobile(
      sliverHeaders: [
        SimpleSliverHeaderDelegate(
          maxExtent: 56,
          child: SnapSheetNested.back(
            title: "tracking.anilist.tracking_progress".i18n,
          ),
        ),
      ],
      slivers: [
        if (state.isLoading)
          const SliverFillRemaining(
            child: Center(child: FCircularProgress.loader()),
          )
        else if (state.media == null)
          SliverFillRemaining(
            child: Center(
              child: Text('tracking.anilist.failed_load_media'.i18n),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Padding(
                  // Mobile: the scaffold already pads.
                  padding: EdgeInsets.symmetric(
                    horizontal: DeviceUtil.isMobileLayout(context) ? 0 : 16,
                  ),
                  child: Row(
                    children: [
                      if (state.media!.coverImage.large != null)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: ImageWidget(
                            imageUrl: state.media!.coverImage.large!,
                            width: 60,
                            height: 90,
                          ),
                        ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              state.media!.title.userPreferred ??
                                  'common.unknown'.i18n,
                              style: context.theme.typography.body.md.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 2,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                state.media!.status,
                                if (state.media!.episodes != null)
                                  '${'tracking.anilist.total'.i18n}: ${state.media!.episodes} ${'media.episodes'.i18n}',
                                if (state.media!.chapters != null)
                                  '${'tracking.anilist.total'.i18n}: ${state.media!.chapters} ${'media.chapters'.i18n}',
                                if (state.media!.status == "RELEASING" &&
                                    state.media!.nextAiringEpisode != null)
                                  '${'tracking.anilist.aired'.i18n}: ${state.media!.nextAiringEpisode!.episode - 1}',
                              ].join(' • '),
                              style: TextStyle(
                                color: context.theme.colors.mutedForeground,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FTileGroup(
                  children: [
                    FTile(
                      title: Text('common.status'.i18n),
                      subtitle: Text(
                        AniListProvider.mediaListStatusToTranslate(
                          state.status,
                          state.media!.type == "MANGA"
                              ? AnilistType.manga
                              : AnilistType.anime,
                        ),
                      ),
                      onPress: pickStatus,
                    ),
                    FTile(
                      title: Text('tracking.anilist.progress'.i18n),
                      subtitle: Text(
                        '${state.progress} / ${state.media!.episodes ?? state.media!.chapters ?? '?'}',
                      ),
                      onPress: pickProgress,
                    ),
                    FTile(
                      title: Text('tracking.anilist.score'.i18n),
                      subtitle: Text(state.score.toString()),
                      onPress: pickScore,
                    ),
                  ],
                ),
                const SizedBox(height: 32),
                Padding(
                  // Mobile: the scaffold already pads.
                  padding: EdgeInsets.symmetric(
                    horizontal: DeviceUtil.isMobileLayout(context) ? 0 : 16,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: FButton(
                          onPress: state.isSaving ? null : saveProgress,
                          child: state.isSaving
                              ? const FCircularProgress.loader()
                              : Text('tracking.anilist.save_progress'.i18n),
                        ),
                      ),
                      if (param.isLinked) ...[
                        const SizedBox(width: 12),
                        FButton.icon(
                          variant: .outline,
                          onPress: state.isSaving ? null : unlinkTracker,
                          child: const Icon(FLucideIcons.unlink),
                        ),
                      ],
                      if (state.entry != null) ...[
                        const SizedBox(width: 12),
                        FButton.icon(
                          variant: .destructive,
                          onPress: state.isSaving
                              ? null
                              : showDeleteConfirmation,
                          child: const Icon(FLucideIcons.trash2),
                        ),
                      ],
                    ],
                  ),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}
