import 'package:extended_image/extended_image.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/tracking/tracker_record.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/tmdb_model.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/ui/core/widget/app_svgs.dart';
import 'package:miru_alpha/ui/features/detail/widget/anilist_search_dialog.dart';
import 'package:miru_alpha/ui/features/detail/widget/anilist_tracking_dialog.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/tracking/anilist_provider.dart';
import 'package:miru_alpha/utils/tracking/tmdb.dart';

/// AniList tracker state for the detail page: status, progress, dialog.
class _AnilistTracking {
  _AnilistTracking(
    WidgetRef ref, {
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
  }) : tracker = ref
           .watch(detailPr.select((s) => s.detailInfo?.trackers))
           ?.of(proto.TrackerProvider.TRACKER_PROVIDER_ANILIST);

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;
  final proto.Tracker? tracker;

  bool get linked => tracker != null;

  String? get status => tracker == null
      ? null
      : AniListProvider.mediaListStatusToTranslate(
          AniListProvider.stringToMediaListStatus(tracker!.status),
          meta.type == ExtensionType.bangumi
              ? AnilistType.anime
              : AnilistType.manga,
        );

  String? get progress {
    final t = tracker;
    if (t == null) return null;
    return t.hasTotalProgress() && t.totalProgress != 0
        ? '${t.progress} / ${t.totalProgress}'
        : '${t.progress}';
  }

  /// Linked → progress dialog; unlinked → search (link) dialog.
  void open(BuildContext context) {
    final t = tracker;
    if (t != null) {
      showFDialog(
        context: context,
        builder: (context, style, animation) => AnilistTrackingDialog(
          param: AnilistProgressParam(
            mediaId: int.parse(t.trackerId),
            detailUrl: detailUrl,
            package: meta.packageName,
            isLinked: true,
          ),
          detailPr: detailPr,
          style: style,
          animation: animation,
        ),
      );
      return;
    }
    showFDialog(
      context: context,
      builder: (context, style, animation) => AnilistSearchDialog(
        title: detail.title,
        type: meta.type,
        detailUrl: detailUrl,
        package: meta.packageName,
        detailPr: detailPr,
        animation: animation,
        style: style,
      ),
    );
  }
}

/// AniList tile: linked → progress dialog, unlinked → search dialog.
class DesktopTrackingGroup extends ConsumerWidget {
  const DesktopTrackingGroup({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = _AnilistTracking(
      ref,
      detail: detail,
      meta: meta,
      detailUrl: detailUrl,
      detailPr: detailPr,
    );
    return FTileGroup(
      label: Text('tracking.name'.i18n),
      children: [
        FTile(
          prefix: anilistLogo(size: 20, color: context.theme.colors.foreground),
          title: Text('tracking.anilist.name'.i18n),
          subtitle: Text(t.status ?? 'tracking.not_linked'.i18n),
          details: t.progress == null ? null : Text(t.progress!),
          suffix: Icon(
            t.linked ? FLucideIcons.chevronRight : FLucideIcons.link,
          ),
          onPress: () => t.open(context),
        ),
      ],
    );
  }
}

/// Floating tracking summary pill for the compact layout's bottom: logo,
/// status · progress, Link / Update action, and a jump to the in-flow
/// Tracking section ([onReveal]).
class DesktopTrackingBar extends ConsumerWidget {
  const DesktopTrackingBar({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
    required this.onReveal,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;
  final VoidCallback onReveal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = _AnilistTracking(
      ref,
      detail: detail,
      meta: meta,
      detailUrl: detailUrl,
      detailPr: detailPr,
    );
    final colors = context.theme.colors;
    final typo = context.theme.typography.body;
    final summary = [
      t.status ?? 'tracking.not_linked'.i18n,
      ?t.progress,
    ].join('  ·  ');

    return Container(
      height: 48,
      padding: const EdgeInsets.only(left: 4, right: 6),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: colors.border),
        boxShadow: [
          BoxShadow(
            color: colors.foreground.withAlpha(28),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // body: jump to the section
          FTappable(
            onPress: onReveal,
            semanticsLabel: 'detail.show_tracking'.i18n,
            builder: (context, states, child) => Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: states.contains(FTappableVariant.hovered)
                    ? colors.secondary
                    : null,
              ),
              child: child,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                anilistLogo(size: 16, color: colors.foreground),
                const SizedBox(width: 10),
                Text(
                  'tracking.anilist.name'.i18n,
                  style: typo.sm.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.foreground,
                  ),
                ),
                const SizedBox(width: 8),
                if (t.linked)
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      color: colors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                Text(
                  summary,
                  style: typo.sm.copyWith(color: colors.mutedForeground),
                ),
                const SizedBox(width: 6),
                Icon(
                  FLucideIcons.chevronDown,
                  size: 14,
                  color: colors.mutedForeground,
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          FButton(
            size: .sm,
            mainAxisSize: .min,
            variant: .secondary,
            prefix: Icon(t.linked ? FLucideIcons.pencil : FLucideIcons.link),
            onPress: () => t.open(context),
            child: Text(t.linked ? 'common.update'.i18n : 'tracking.link'.i18n),
          ),
        ],
      ),
    );
  }
}

/// TMDB cast: first [_cap] members, "Show all" expands.
class DesktopCastGroup extends HookConsumerWidget {
  const DesktopCastGroup({
    super.key,
    required this.detailPr,
    required this.mediaTitle,
  });

  final DetialProvider detailPr;
  final String mediaTitle;

  static const _cap = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tmdb = ref.watch(detailPr.select((s) => s.tmdbDetail));
    final loading = useState(tmdb == null);
    final expanded = useState(false);

    useEffect(() {
      if (tmdb != null) {
        loading.value = false;
        return null;
      }
      var alive = true;
      Future.microtask(() async {
        final notifier = ref.read(detailPr.notifier);
        final mediaType = notifier.meta.type == ExtensionType.bangumi
            ? 'tv'
            : 'movie';
        try {
          await notifier.fetchTMDBDetail(mediaTitle, mediaType);
        } catch (_) {
          // optional metadata
        }
        if (alive) loading.value = false;
      });
      return () => alive = false;
    }, const []);

    final casts = tmdb?.casts ?? const <TMDBCast>[];
    final shown = expanded.value ? casts : casts.take(_cap).toList();
    final muted = context.theme.colors.mutedForeground;

    return FTileGroup(
      label: Text('media.cast'.i18n),
      children: [
        if (loading.value)
          FTile(
            enabled: false,
            prefix: const SizedBox.square(
              dimension: 16,
              child: FCircularProgress(),
            ),
            title: Text('detail.loading'.i18n),
          )
        else if (casts.isEmpty)
          FTile(
            enabled: false,
            prefix: Icon(FLucideIcons.users, color: muted),
            title: Text('media.no_cast_found'.i18n),
          )
        else ...[
          for (final cast in shown) _castTile(context, cast),
          if (casts.length > _cap)
            FTile(
              prefix: Icon(
                expanded.value
                    ? FLucideIcons.chevronUp
                    : FLucideIcons.chevronDown,
              ),
              title: Text(
                expanded.value
                    ? 'media.show_less'.i18n
                    : 'detail.show_all'.fill({'count': '${casts.length}'}),
              ),
              onPress: () => expanded.value = !expanded.value,
            ),
        ],
      ],
    );
  }

  FTile _castTile(BuildContext context, TMDBCast cast) {
    final path = cast.profilePath;
    final hasPhoto = path != null && path.isNotEmpty;
    final initial = Text(
      cast.name.isEmpty ? '?' : cast.name.characters.first,
      style: context.theme.typography.body.xs,
    );
    return FTile(
      prefix: hasPhoto
          ? FAvatar(
              size: 32,
              semanticsLabel: cast.name,
              image: ExtendedNetworkImageProvider(
                MiruRequest.proxyUrl(TMDBProvider.getImageUrl(path)).toString(),
                retries: 1,
              ),
              fallback: initial,
            )
          : FAvatar.raw(size: 32, child: Center(child: initial)),
      title: Text(cast.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: cast.character.isEmpty
          ? null
          : Text(cast.character, maxLines: 1, overflow: TextOverflow.ellipsis),
    );
  }
}
