import 'package:miru_alpha/data/services/trackers/anilist_tracker.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_track_page_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/miru_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';
import 'package:miru_alpha/provider/tracking/tracker_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_mark.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_row_parts.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_service.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_controls.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_score_sheet.dart';

/// The AniList row: identity, live state, quick status pills, and the
/// score control.
///
/// The row's skeleton — leading mark, flexing title/subtitle column,
/// trailing control, the pills band below — is the core [MiruTile] builder;
/// this widget only composes the tracking-specific slot content.
class TrackerServiceRow extends ConsumerWidget {
  const TrackerServiceRow({
    super.key,
    required this.service,
    required this.st,
    required this.isAnime,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
  });

  final TrackerService service;
  final AnilistTrackPageState? st;
  final bool isAnime;
  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final notifier = st == null
        ? null
        : ref.read(anilistTrackPageProvider(_mediaId).notifier);
    // Until AniList answers, what is saved with the detail.
    final live = st != null && st!.fresh && st!.entry != null ? st : null;
    final current =
        live?.status ??
        AniListProvider.stringToMediaListStatus(service.status ?? '');
    final progress = live?.progress ?? service.progress;
    final total = live?.totalProgress ?? service.totalProgress;
    final score = live?.score ?? service.score;
    final anilistAccount = ref.watch(anilistAccountProvider);
    final isAnilistLoggedIn = anilistAccount.value != null;
    final waiting = ref.watch(trackingLoginProvider) == service.provider;

    return MiruTile(
      leading: const TrackerMark(AnilistTracker()),
      gap: 10,
      subtitleGap: 0,
      belowGap: 2,
      // The link button brings its own space on the right.
      padding: EdgeInsets.fromLTRB(12, 8, service.isLinked ? 0 : 12, 8),
      title: Row(
        spacing: 8,
        children: [
          Flexible(
            child: Text(
              service.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.theme.typography.body.sm.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (service.isLinked) const _ConnectedBadge(),
        ],
      ),
      subtitle: Text(
        waiting
            ? 'tracking.waiting'.fill({'provider': service.label})
            : !service.isLinked
            ? 'tracking.not_linked'.i18n
            : total > 0
            ? 'detail.of'.fill({'n': '$progress', 'total': '$total'})
            : '$progress',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: context.theme.typography.body.xs.copyWith(
          color: colors.mutedForeground,
        ),
      ),
      trailing: service.isLinked
          ? TrackerSiteButton(
              site: service.label,
              page: Uri.parse(
                'https://anilist.co/'
                '${meta.type == ExtensionType.manga ? 'manga' : 'anime'}'
                '/$_mediaId',
              ),
            )
          : isAnilistLoggedIn
          ? TrackerRowButton(
              icon: FLucideIcons.link,
              label: 'tracking.link'.i18n,
              onPress: () => _link(context),
            )
          : const TrackerLoginButton(AnilistTracker()),
      below: service.isLinked && notifier != null
          ? Wrap(
              spacing: 6,
              children: [
                for (final status in const [
                  AnilistMediaListStatus.current,
                  AnilistMediaListStatus.planning,
                  AnilistMediaListStatus.completed,
                ])
                  TrackerStatusPill(
                    label: AniListProvider.mediaListStatusToTranslate(
                      status,
                      isAnime ? AnilistType.anime : AnilistType.manga,
                    ),
                    selected: current == status,
                    onPress: () => _setStatus(ref, notifier, status),
                  ),
                TrackerScoreButton(
                  score: score ?? 0,
                  onPress: () => _editScore(context, ref, notifier, score ?? 0),
                ),
              ],
            )
          : null,
    );
  }

  int get _mediaId => int.tryParse(service.trackerId ?? '') ?? 0;

  /// A save sends status, progress and score together: without AniList's own
  /// it would overwrite them with blanks.
  Future<bool> _ready(WidgetRef ref, AnilistTrackPage notifier) async {
    final page = anilistTrackPageProvider(_mediaId);
    if (!ref.read(page).fresh && !await notifier.refresh()) {
      showSimpleToast('tracking.refresh_failed'.i18n, 3);
      return false;
    }
    if (!ref.context.mounted) return false;
    // Not on the user's list there (any more): goes back as it was.
    if (ref.read(page).entry == null) notifier.setProgress(service.progress);
    return true;
  }

  Future<void> _setStatus(
    WidgetRef ref,
    AnilistTrackPage notifier,
    AnilistMediaListStatus status,
  ) async {
    if (!await _ready(ref, notifier)) return;
    notifier.setStatus(status);
    final ok = await notifier.saveProgress(
      detailUrl: detailUrl,
      package: meta.packageName,
      title: detail.title,
    );
    if (!ok) {
      showSimpleToast('tracking.anilist.progress_save_failed'.i18n);
      // What it really is.
      await notifier.refresh();
    }
  }

  Future<void> _editScore(
    BuildContext context,
    WidgetRef ref,
    AnilistTrackPage notifier,
    double score,
  ) async {
    final result = await showTrackerScoreSheet(context, initial: score);
    if (result == null || !context.mounted) return;
    if (!await _ready(ref, notifier)) return;
    notifier.setScore(result);
    final ok = await notifier.saveProgress(
      detailUrl: detailUrl,
      package: meta.packageName,
      title: detail.title,
    );
    if (!ok) {
      showSimpleToast('tracking.anilist.progress_save_failed'.i18n);
      // What it really is.
      await notifier.refresh();
    }
  }

  void _link(BuildContext context) {
    context.push(
      '/anilistSearch',
      extra: AnilistSearchParam(
        title: detail.title,
        type: meta.type,
        detailUrl: detailUrl,
        package: meta.packageName,
        detailPr: detailPr,
      ),
    );
  }
}

/// Linked, as a word and a tick.
class _ConnectedBadge extends StatelessWidget {
  const _ConnectedBadge();

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colors.secondary,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(FLucideIcons.check, size: 12, color: colors.primaryInk),
          Text(
            'tracking.connected'.i18n,
            style: context.theme.typography.body.xs2.copyWith(
              color: colors.secondaryForeground,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
