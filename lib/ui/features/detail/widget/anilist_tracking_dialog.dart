import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/anilist_model.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_track_page_provider.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/number_stepper.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';

/// Desktop editor for one AniList entry: from the detail page ([detailPr]
/// then shows the change) or from the tracking page. Pops true when something
/// was saved.
class AnilistTrackingDialog extends ConsumerWidget {
  const AnilistTrackingDialog({
    super.key,
    required this.param,
    this.detailPr,
    required this.animation,
    required this.style,
  });

  final AnilistProgressParam param;
  final DetialProvider? detailPr;
  final Animation<double> animation;
  final FDialogStyle style;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(anilistTrackPageProvider(param.mediaId));
    final notifier = ref.read(anilistTrackPageProvider(param.mediaId).notifier);
    final media = state.media;

    /// Runs [action], says how it went, closes when it worked.
    Future<void> apply(
      Future<bool> Function() action, {
      required String done,
      required String failed,
    }) async {
      final success = await action();
      if (!context.mounted) return;
      showSimpleToast((success ? done : failed).i18n);
      if (!success) return;
      if (detailPr case final detailPr?) {
        ref
            .read(detailPr.notifier)
            .fetchDetailInfo(param.package, param.detailUrl);
      }
      Navigator.of(context).pop(true);
    }

    Future<void> save() => apply(
      () => notifier.saveProgress(
        detailUrl: param.detailUrl,
        package: param.package,
        title: media?.title.userPreferred ?? 'common.unknown'.i18n,
      ),
      done: 'tracking.anilist.progress_saved',
      failed: 'tracking.anilist.progress_save_failed',
    );

    Future<void> unlink() => apply(
      () => notifier.unlinkTracker(
        detailUrl: param.detailUrl,
        package: param.package,
      ),
      done: 'tracking.anilist.tracker_unlinked',
      failed: 'tracking.anilist.tracker_unlink_failed',
    );

    Future<void> delete() async {
      final confirmed = await showMiruDialog<bool>(
        context: context,
        title: Text('common.warning'.i18n),
        body: Text(
          'tracking.anilist.delete_warning'.i18n.fill({'provider': 'AniList'}),
        ),
        actions: [
          FButton(
            variant: .ghost,
            onPress: () => Navigator.of(context).pop(),
            child: Text('common.cancel'.i18n),
          ),
          FButton(
            variant: .destructive,
            onPress: () => Navigator.of(context).pop(true),
            child: Text('common.delete'.i18n),
          ),
        ],
      );
      if (confirmed != true || !context.mounted) return;
      await apply(
        () => notifier.deleteEntry(
          detailUrl: param.detailUrl,
          package: param.package,
        ),
        done: 'tracking.anilist.entry_deleted',
        failed: 'tracking.anilist.entry_delete_failed',
      );
    }

    if (media == null) {
      return MiruDialog(
        style: style,
        animation: animation,
        title: Text('tracking.anilist.tracking_progress'.i18n),
        body: state.isLoading
            ? const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                  heightFactor: 1,
                  child: FCircularProgress.loader(),
                ),
              )
            : Text('tracking.anilist.failed_load_media'.i18n),
        actions: [
          FButton(
            variant: .outline,
            onPress: () => Navigator.of(context).pop(),
            child: Text('common.close'.i18n),
          ),
        ],
      );
    }

    final type = media.type == 'MANGA' ? AnilistType.manga : AnilistType.anime;
    final busy = state.isSaving;
    return MiruDialog(
      style: style,
      animation: animation,
      constraints: const BoxConstraints(minWidth: 280, maxWidth: 480),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MediaHeader(media: media),
          const SizedBox(height: 20),
          FSelect<AnilistMediaListStatus>(
            label: Text('common.status'.i18n),
            items: {
              for (final s in AnilistMediaListStatus.values)
                AniListProvider.mediaListStatusToTranslate(s, type): s,
            },
            control: .lifted(
              value: state.status,
              onChange: (s) {
                if (s != null) notifier.setStatus(s);
              },
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 16,
            children: [
              Expanded(
                child: NumberStepper(
                  label: 'tracking.anilist.progress'.i18n,
                  value: state.progress.toDouble(),
                  max: (media.episodes ?? media.chapters)?.toDouble(),
                  onChanged: (v) => notifier.setProgress(v.toInt()),
                ),
              ),
              Expanded(
                child: NumberStepper(
                  label: 'tracking.anilist.score'.i18n,
                  value: state.score,
                  max: 10,
                  step: .5,
                  decimals: true,
                  onChanged: notifier.setScore,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            spacing: 8,
            children: [
              if (state.entry != null)
                _IconAction(
                  icon: FLucideIcons.trash2,
                  label: 'tracking.delete_entry'.i18n,
                  onPress: busy ? null : delete,
                ),
              if (param.isLinked)
                _IconAction(
                  icon: FLucideIcons.unlink,
                  label: 'tracking.unlink'.i18n,
                  onPress: busy ? null : unlink,
                ),
              const Spacer(),
              FButton(
                variant: .ghost,
                mainAxisSize: .min,
                onPress: () => Navigator.of(context).pop(),
                child: Text('common.cancel'.i18n),
              ),
              FButton(
                mainAxisSize: .min,
                onPress: busy ? null : save,
                prefix: busy ? const FCircularProgress() : null,
                child: Text('common.save'.i18n),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MediaHeader extends StatelessWidget {
  const _MediaHeader({required this.media});

  final AnilistMedia media;

  @override
  Widget build(BuildContext context) {
    final t = context.theme;
    final total = media.episodes ?? media.chapters;
    final unit = media.episodes != null ? 'media.episodes' : 'media.chapters';
    final next = media.nextAiringEpisode;
    return Row(
      spacing: 16,
      children: [
        if (media.coverImage.large case final cover?)
          ImageWidget(
            imageUrl: cover,
            width: 60,
            height: 90,
            fit: BoxFit.cover,
            borderRadius: 8,
          ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                media.title.userPreferred ?? 'common.unknown'.i18n,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: t.typography.body.md.copyWith(
                  color: t.colors.foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (total != null || next != null) ...[
                const SizedBox(height: 4),
                Text(
                  [
                    if (total != null) '$total ${unit.i18n}',
                    if (next != null)
                      '${'tracking.anilist.aired'.i18n}: ${next.episode - 1}',
                  ].join(' · '),
                  style: t.typography.body.sm.copyWith(
                    color: t.colors.mutedForeground,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.label,
    required this.onPress,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPress;

  @override
  Widget build(BuildContext context) => FTooltip(
    tipBuilder: (_, _) => Text(label),
    child: FButton.icon(
      variant: .ghost,
      semanticsLabel: label,
      onPress: onPress,
      child: Icon(icon),
    ),
  );
}
