import 'package:miru_alpha/ui/core/widget/app_svgs.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_track_page_provider.dart';
import 'package:miru_alpha/provider/tracking/anilist_provider.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/miru_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_service.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_controls.dart';
import 'package:miru_alpha/ui/features/detail/widget/tracking/tracker_score_sheet.dart';

/// The AniList mark: the logo in a small bordered chip.
class AnilistMark extends StatelessWidget {
  const AnilistMark({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.muted,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: colors.border),
      ),
      child: anilistLogo(size: 14, color: colors.foreground),
    );
  }
}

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
    // The live AniList state only wins once it has actually loaded: its
    // initial value is all zeros, which would blank out the record the
    // backend already holds for this detail.
    final live = st?.isLoading == false ? st : null;
    final progress = live?.progress ?? service.progress;
    final total = live?.totalProgress ?? service.totalProgress;
    final score = live?.score ?? service.score;
    final anilistAccount = ref.watch(anilistAccountProvider);
    final isAnilistLoggedIn = anilistAccount.value != null;

    return MiruTile(
      leading: const AnilistMark(),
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
        !service.isLinked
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
          ? SizedBox.square(
              dimension: 44,
              child: FButton.icon(
                variant: .ghost,
                semanticsLabel: 'tracking.open_site'.fill({
                  'site': service.label,
                }),
                onPress: () => _openProvider(context),
                child: const Icon(FLucideIcons.externalLink, size: 18),
              ),
            )
          : FButton(
              variant: .outline,
              mainAxisSize: .min,
              onPress: service.isAnilist && !isAnilistLoggedIn
                  ? () => _loginAnilist(ref, context)
                  : () => _link(context),
              child: Text(
                service.isAnilist && !isAnilistLoggedIn
                    ? 'tracking.login'.i18n
                    : 'tracking.link'.i18n,
              ),
            ),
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
                    selected: st?.status == status,
                    onPress: () => _setStatus(context, notifier, status),
                  ),
                TrackerScoreButton(
                  score: score ?? 0,
                  onPress: () => _editScore(context, ref, notifier),
                ),
              ],
            )
          : null,
    );
  }

  int get _mediaId => int.tryParse(service.trackerId ?? '') ?? 0;

  Future<void> _setStatus(
    BuildContext context,
    AnilistTrackPage notifier,
    AnilistMediaListStatus status,
  ) async {
    notifier.setStatus(status);
    final ok = await notifier.saveProgress(
      detailUrl: detailUrl,
      package: meta.packageName,
      title: detail.title,
    );
    if (!ok) {
      showSimpleToast('tracking.anilist.progress_save_failed'.i18n);
    }
  }

  Future<void> _editScore(
    BuildContext context,
    WidgetRef ref,
    AnilistTrackPage notifier,
  ) async {
    final result = await showFSheet<double>(
      context: context,
      side: .btt,
      mainAxisMaxRatio: null,
      builder: (context) => TrackerScoreSheet(
        initial: st?.score ?? service.score ?? 0,
        themeData: ref.read(applicationControllerProvider).themeData,
      ),
    );
    if (result == null) return;
    notifier.setScore(result);
    final ok = await notifier.saveProgress(
      detailUrl: detailUrl,
      package: meta.packageName,
      title: detail.title,
    );
    if (!ok) {
      showSimpleToast('tracking.anilist.progress_save_failed'.i18n);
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

  void _loginAnilist(WidgetRef ref, BuildContext context) {
    ref.read(anilistAccountProvider.notifier).login();
  }

  /// Opens the media's page on the provider site.
  Future<void> _openProvider(BuildContext context) async {
    if (!service.isAnilist) return;
    final id = _mediaId;
    if (id == 0) return;
    final kind = meta.type == ExtensionType.manga ? 'manga' : 'anime';
    final url = Uri.parse('https://anilist.co/$kind/$id');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      showSimpleToast('common.error'.i18n);
    }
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
