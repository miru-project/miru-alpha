import 'package:extended_image/extended_image.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/tmdb_model.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/detail/widget/info/detail_panel_header.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';
import 'package:miru_alpha/utils/tracking/tmdb.dart';

/// Expanded cast panel: the voice cast list with avatar, role and the
/// character each actor plays.
class CastPanel extends HookConsumerWidget {
  const CastPanel({
    super.key,
    required this.detailPr,
    required this.mediaTitle,
  });

  final DetialProvider detailPr;
  final String mediaTitle;

  /// Shown before "Show all".
  static const _few = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final tmdb = ref.watch(detailPr.select((value) => value.tmdbDetail));
    final casts = tmdb?.casts ?? const <TMDBCast>[];
    final isLoading = useState(false);
    final hasAttempted = useState(false);
    final all = useState(false);

    useEffect(() {
      if (casts.isEmpty && !hasAttempted.value) {
        isLoading.value = true;
        hasAttempted.value = true;
        Future.microtask(() async {
          final extensionType = ref.read(detailPr.notifier).meta.type;
          final mediaType = extensionType == ExtensionType.bangumi
              ? "tv"
              : "movie";
          try {
            await ref
                .read(detailPr.notifier)
                .fetchTMDBDetail(mediaTitle, mediaType);
          } catch (e) {
            // Optional metadata: ends as "no cast", never as a spinner.
            logger.warning('Cast lookup failed: $e');
          }
          if (context.mounted) isLoading.value = false;
        });
      }
      return null;
    }, const []);

    if (isLoading.value) {
      return const MiruCard(
        child: SizedBox(
          height: 120,
          child: Center(child: FCircularProgress.loader()),
        ),
      );
    }

    if (casts.isEmpty) {
      return MiruCard(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Text(
              'media.no_cast_found'.i18n,
              style: context.theme.typography.body.xs.copyWith(
                color: colors.mutedForeground,
              ),
            ),
          ),
        ),
      );
    }

    return MiruCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DetailPanelHeader(title: 'media.cast_panel_title'.i18n),
          cardDivider(context),
          for (final (i, cast)
              in (all.value ? casts : casts.take(_few)).indexed) ...[
            if (i > 0) cardDivider(context),
            _CastRow(cast: cast, rank: i),
          ],
          if (casts.length > _few && !all.value) ...[
            cardDivider(context),
            SizedBox(
              width: double.infinity,
              child: FButton(
                variant: .ghost,
                onPress: () => all.value = true,
                child: Text(
                  'detail.show_all'.fill({'count': '${casts.length}'}),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One cast member row: avatar, name, character, and a role badge derived
/// from the billing order TMDB returns.
class _CastRow extends StatelessWidget {
  const _CastRow({required this.cast, required this.rank});

  final TMDBCast cast;
  final int rank;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final isMain = rank < 2;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          if (cast.profilePath != null && cast.profilePath!.isNotEmpty)
            FAvatar(
              size: 36,
              image: ExtendedNetworkImageProvider(
                MiruRequest.proxyUrl(
                  TMDBProvider.getImageUrl(cast.profilePath!),
                ).toString(),
                retries: 1,
              ),
            )
          else
            FAvatar.raw(
              size: 36,
              child: Text(
                _initials(cast.name),
                style: context.theme.typography.body.xs2.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cast.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.theme.typography.body.sm.copyWith(
                    color: colors.foreground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  'media.cast_as'.fill({'name': cast.character}),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.theme.typography.body.xs.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          FBadge(
            variant: .secondary,
            style: .delta(
              padding: EdgeInsetsGeometryDelta.value(
                const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              ),
            ),
            child: Text(
              isMain
                  ? 'media.cast_role_main'.i18n
                  : 'media.cast_role_supporting'.i18n,
              style: context.theme.typography.body.xs2.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Up to two initials of the actor's name.
  static String _initials(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first.substring(0, 1) + parts.last.substring(0, 1))
        .toUpperCase();
  }
}

/// One-pixel card-internal divider.
Widget cardDivider(BuildContext context) => SizedBox(
  height: 1,
  width: double.infinity,
  child: DecoratedBox(
    decoration: BoxDecoration(color: context.theme.colors.border),
  ),
);
