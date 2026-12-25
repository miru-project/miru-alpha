import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/ui/features/search/widget/search_filter_controls.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/genre_chip.dart';
import 'package:miru_alpha/ui/features/detail/widget/favorite/favorite_title.dart';

/// Genres of the title: the tags its source ships, else TMDB's when
/// [tmdbFallback] is on (mobile). A chip opens a menu: search the source for
/// it, or make it one of the user's own tags; the chip then carries the tag icon.
class DetailTagChips extends HookConsumerWidget {
  const DetailTagChips({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailPr,
    this.tmdbFallback = true,
    this.padding = EdgeInsets.zero,
    this.rail = false,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final DetialProvider detailPr;

  /// Fetch TMDB genres when the extension ships no tags. Off for surfaces
  /// that never showed TMDB genres, so they gain only real metadata tags.
  final bool tmdbFallback;

  /// Around the chips; nothing when there are none.
  final EdgeInsets padding;

  /// One line that scrolls sideways (mobile), instead of a folding wrap.
  final bool rail;

  /// AniList alone ships 20+ per title; the rest wait behind a pill.
  static const _collapsed = 8;

  /// The extension's own detail tags — trimmed, deduped, with a tag naming
  /// the media type removed. The single definition every surface gates on.
  static List<String> metadataTagsOf(Detail detail, ExtensionType type) =>
      (detail.tags ?? const <String>[])
          .map((tag) => tag.trim())
          .where((tag) => tag.isNotEmpty && tag != detailTypeLabel(type))
          .toSet()
          .toList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = FavoriteTitle(
      detail: detail,
      meta: meta,
      detailUrl: detail.detailUrl,
    );
    final mine = title.watch(ref);
    final expanded = useState(false);

    // Metadata tags win: the source site tags this exact item, while a TMDB
    // genre list is only a best-effort title match.
    final metadataTags = metadataTagsOf(detail, meta.type);

    useEffect(() {
      // Cheapest path: no TMDB search when the extension already tagged the
      // item — the request would fetch genres the chips never render.
      if (!tmdbFallback || metadataTags.isNotEmpty) return null;
      final notifier = ref.read(detailPr.notifier);
      Future.microtask(() async {
        try {
          final mediaType = meta.type == ExtensionType.bangumi ? 'tv' : 'movie';
          await notifier.fetchTMDBDetail(detail.title, mediaType);
        } catch (_) {
          // TMDB is optional metadata: a failed lookup hides the chips
          // instead of failing the detail page.
        }
      });
      return null;
    }, const []);

    final tags = metadataTags.isNotEmpty
        ? metadataTags
        : ref
              .watch(
                detailPr.select(
                  (value) => value.tmdbDetail?.genres ?? const <String>[],
                ),
              )
              .where((genre) => genre != detailTypeLabel(meta.type))
              .toList();
    if (tags.isEmpty) return const SizedBox.shrink();

    GenreChip chip(String tag) => GenreChip(
      key: ValueKey(tag),
      genre: tag,
      title: title,
      mine: FavoriteTitle.holds(mine, tag),
    );
    if (rail) {
      return Padding(
        padding: padding,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // Runs out under the page's edges, not at the gutter.
          clipBehavior: Clip.none,
          child: Row(spacing: 6, children: [for (final t in tags) chip(t)]),
        ),
      );
    }

    // A pill that hides a single genre saves nothing.
    final folds = tags.length > _collapsed + 1;
    final shown = folds && !expanded.value ? tags.take(_collapsed) : tags;
    return Padding(
      padding: padding,
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final tag in shown) chip(tag),
          if (folds)
            Semantics(
              label: expanded.value
                  ? 'detail.genre_less'.i18n
                  : 'detail.genre_more'.fill({
                      'count': '${tags.length - _collapsed}',
                    }),
              child: SearchPill(
                label: expanded.value
                    ? 'media.show_less'.i18n
                    : '+${tags.length - _collapsed}',
                selected: false,
                onTap: () {
                  context.theme.hapticFeedback.selectionClick();
                  expanded.value = !expanded.value;
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Display label of an extension type. A metadata tag (or TMDB genre) equal
/// to it is filtered out — the media type is deliberately not rendered on
/// the detail page, so a type-named tag would be a duplicate with no source.
String detailTypeLabel(ExtensionType type) => switch (type) {
  ExtensionType.bangumi => 'media.video'.i18n,
  ExtensionType.manga => 'media.manga'.i18n,
  ExtensionType.fikushon => 'media.novel'.i18n,
  ExtensionType.all => 'common.all'.i18n,
};
