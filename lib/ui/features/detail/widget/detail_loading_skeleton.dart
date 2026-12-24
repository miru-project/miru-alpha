import 'package:extended_image/extended_image.dart';
import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/utils/core/episode_label.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/http/request.dart';

import 'desktop_detail_hero.dart';
import 'desktop_detail_layout.dart';
import 'detail_section.dart';
import 'mobile_detail_hero.dart';
import 'mobile_detail_silverlist.dart';

import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';

/// Desktop skeleton: same [DesktopDetailLayout] frame as the loaded page.
/// Route phase: tapped card's title/cover real; detail-known phase
/// ([detail]): real title, cover, description and episode names.
class DesktopDetailSkeletonContent extends StatelessWidget {
  const DesktopDetailSkeletonContent({
    super.key,
    required this.meta,
    this.items,
    this.index = 0,
    this.detail,
  });
  final ExtensionMeta meta;
  final List<ExtensionListItem>? items;
  final int index;
  final Detail? detail;

  ExtensionListItem? get _card {
    final it = items;
    if (it != null && index >= 0 && index < it.length) return it[index];
    return null;
  }

  String get _title {
    final d = detail;
    if (d != null && d.title.isNotEmpty) return d.title;
    final c = _card;
    return c != null && c.title.isNotEmpty ? c.title : meta.name;
  }

  String get _coverUrl => detail?.cover ?? _card?.cover ?? '';

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final desc = detail?.desc?.trim() ?? '';
    final names = [
      for (final e in detail?.episodes?.firstOrNull?.urls ?? const []) e.name,
    ].take(12).toList();
    return DesktopDetailLayout(
      hero: (compact) {
        final w = compact
            ? DesktopDetailSpacing.coverCompact
            : DesktopDetailSpacing.coverWide;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: w,
              height: w * 1.5,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.border),
              ),
              child: _coverUrl.isEmpty
                  ? DetailSkeleton(width: w, height: w * 1.5, borderRadius: 0)
                  : ExtendedImage.network(
                      MiruRequest.proxyUrl(_coverUrl).toString(),
                      retries: 1,
                      fit: BoxFit.cover,
                      loadStateChanged: (state) =>
                          state.extendedImageLoadState == LoadState.completed
                          ? null
                          : DetailSkeleton(
                              width: w,
                              height: w * 1.5,
                              borderRadius: 0,
                            ),
                    ),
            ),
            const SizedBox(width: DesktopDetailSpacing.gutter),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: context.theme.typography.body.xl3.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      letterSpacing: -0.4,
                      color: colors.foreground,
                    ),
                  ),
                  const SizedBox(height: DesktopDetailSpacing.tight),
                  Text(
                    meta.name,
                    style: context.theme.typography.body.sm.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: DesktopDetailSpacing.block),
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: DesktopDetailSpacing.proseMax,
                    ),
                    child: desc.isNotEmpty
                        ? Text(
                            desc,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: context.theme.typography.body.sm.copyWith(
                              color: colors.mutedForeground,
                              height: 1.5,
                            ),
                          )
                        : const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              DetailSkeleton(height: 14),
                              SizedBox(height: 8),
                              DetailSkeleton(height: 14),
                              SizedBox(height: 8),
                              DetailSkeleton(height: 14, width: 280),
                            ],
                          ),
                  ),
                  const SizedBox(height: DesktopDetailSpacing.gutter),
                  const Wrap(
                    spacing: DesktopDetailSpacing.tight,
                    runSpacing: DesktopDetailSpacing.tight,
                    children: [
                      DetailSkeleton(width: 140, height: 36, borderRadius: 8),
                      DetailSkeleton(width: 120, height: 36, borderRadius: 8),
                      DetailSkeleton(width: 120, height: 36, borderRadius: 8),
                      DetailSkeleton(width: 110, height: 36, borderRadius: 8),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
      main: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 36,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                meta.type == ExtensionType.bangumi
                    ? 'media.episodes'.i18n
                    : 'detail.chapters'.i18n,
                style: context.theme.typography.body.lg.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.foreground,
                ),
              ),
            ),
          ),
          const SizedBox(height: DesktopDetailSpacing.block),
          LayoutBuilder(
            builder: (context, constraints) {
              const gap = 8.0;
              final cols = ((constraints.maxWidth + gap) / (168 + gap))
                  .floor()
                  .clamp(1, 99);
              final tileW = (constraints.maxWidth - (cols - 1) * gap) / cols;
              final count = names.isNotEmpty ? names.length : cols * 2;
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (var i = 0; i < count; i++)
                    Container(
                      width: tileW,
                      height: 44,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: colors.border),
                      ),
                      child: names.isNotEmpty
                          ? Text(
                              names[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.theme.typography.body.sm.copyWith(
                                color: colors.mutedForeground,
                              ),
                            )
                          : const DetailSkeleton(width: 80, height: 12),
                    ),
                ],
              );
            },
          ),
        ],
      ),
      sticky: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'tracking.name'.i18n,
            style: context.theme.typography.body.sm.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.foreground,
            ),
          ),
          const SizedBox(height: DesktopDetailSpacing.tight),
          const DetailSkeleton(height: 56, borderRadius: 8),
        ],
      ),
      side: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'media.cast'.i18n,
            style: context.theme.typography.body.sm.copyWith(
              fontWeight: FontWeight.w500,
              color: colors.foreground,
            ),
          ),
          const SizedBox(height: DesktopDetailSpacing.tight),
          const DetailSkeleton(height: 168, borderRadius: 8),
        ],
      ),
    );
  }
}

/// Mobile skeleton page shown while detail data is loading.
///
/// One skeleton covers the whole load:
///
///   * route phase — the extension `GetDetail` round-trip is running, so
///     only the tapped card's partial info (cover, title) is real;
///   * detail-known phase — the fetched [Detail] is in hand but the
///     [Detial] notifier (history, downloads, favorites) is still
///     resolving; pass [detail] and the skeleton renders the real
///     description, episode group title and episode names, keeping this
///     same skeleton's rich shape instead of swapping to a plainer shell.
///
/// In both phases it mirrors the loaded page's own order and geometry
/// (16px gutters, 112x160 cover with the title/meta column beside it, the
/// full-width CTA, tracking and cast accordions, episode group) so
/// the swap to real content doesn't reflow.
///
/// A third phase — fetch failed ([fetchError]) — keeps the same page
/// shape but only the tapped card's own info (title, cover) stays real: the
/// placeholders for content the fetch can no longer supply are replaced by
/// the retry tile, so the failure never becomes a full-page error.
class MobileDetailSkeletonPage extends StatelessWidget {
  const MobileDetailSkeletonPage({
    super.key,
    required this.meta,
    this.items,
    this.index = 0,
    this.detail,
    this.controller,
    this.fetchError,
    this.fetchStack,
    this.onFetchRetry,
  });
  final ExtensionMeta meta;
  final List<ExtensionListItem>? items;
  final int index;

  /// The fetched detail, once the extension `GetDetail` resolved. Null
  /// during the route-level fetch.
  final Detail? detail;

  /// EasyRefresh's controller when this skeleton stands in for the loaded
  /// body, so pull-to-refresh keeps working while [Detial] resolves.
  final ScrollController? controller;

  /// Set when the detail fetch failed: unobtainable placeholders swap to the
  /// retry tile and the error-details block below the real title/cover.
  final Object? fetchError;

  /// Stack trace accompanying [fetchError], shown in the details block.
  final StackTrace? fetchStack;

  /// Retry callback for the [fetchError] tile (re-runs the detail fetch).
  final VoidCallback? onFetchRetry;

  String get _title {
    final d = detail?.title.trim();
    if (d != null && d.isNotEmpty) return d;
    final it = items;
    if (it != null &&
        index >= 0 &&
        index < it.length &&
        it[index].title.isNotEmpty) {
      return it[index].title;
    }
    return meta.name;
  }

  String get _coverUrl {
    final d = detail?.cover?.trim();
    if (d != null && d.isNotEmpty) return d;
    final it = items;
    if (it != null &&
        index >= 0 &&
        index < it.length &&
        it[index].cover.isNotEmpty) {
      return it[index].cover;
    }
    return meta.icon ?? '';
  }

  /// Names of the episode group the page starts on (index 0), or null
  /// while no detail is known yet.
  List<String>? get _episodeNames {
    final groups = detail?.episodes;
    if (groups == null || groups.isEmpty) return null;
    return [for (final e in groups.first.urls) e.name];
  }

  /// Title of that same group, null while no detail is known.
  String? get _groupTitle {
    final groups = detail?.episodes;
    if (groups == null || groups.isEmpty) return null;
    return groups.first.title;
  }

  @override
  Widget build(BuildContext context) {
    final failed = fetchError != null;
    return CustomScrollView(
      controller: controller,
      // Never attach to the PrimaryScrollController: without an explicit
      // controller (the fetch-failed phase) this view would share the page's
      // primary position and dragging the trace would scroll the whole page.
      primary: false,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),
                _HeroSkeleton(
                  key: const Key('skeleton-hero'),
                  title: _title,
                  meta: meta,
                  coverUrl: _coverUrl,
                  description: detail?.desc?.trim() ?? '',
                  placeholders: !failed,
                ),
                const SizedBox(height: 16),
                // Loading→failed cross-fades: the hero (real title/cover)
                // holds still while the placeholders give way to the retry
                // tile and the error-details block.
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  switchInCurve: Curves.easeOut,
                  child: failed
                      ? Column(
                          key: const ValueKey('failed'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            DetailRetryTile(
                              key: const Key('detail-fetch-retry'),
                              title: 'detail.failed_on_source'.i18n.fill({
                                'source': meta.name,
                              }),
                              onRetry: onFetchRetry,
                            ),
                            const SizedBox(height: 16),
                            DetailErrorTrace(
                              error: fetchError,
                              stackTrace: fetchStack,
                            ),
                          ],
                        )
                      : Column(
                          key: const ValueKey('loading'),
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _TrackersCastSectionSkeleton(
                              key: Key('skeleton-trackers-cast'),
                            ),
                            // Content's episodes section now opens with a
                            // 24px top padding (space-y-4 + pt-2); the
                            // skeleton gap matches it so the section's top
                            // edge doesn't move on the swap.
                            const SizedBox(height: 24),
                            _EpisodeListSkeleton(
                              key: const Key('skeleton-episodes'),
                              episodeNames: _episodeNames,
                              groupTitle: _groupTitle,
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 300)),
      ],
    );
  }
}

/// Hero skeleton: the real cover beside the real title / merged meta row,
/// then the inert full-width CTA bar and the description with its Read
/// more row below — mirrors `MobileDetailHero`, drawing real text wherever
/// the data already exists (the fetched description at the detail-known
/// phase).
class _HeroSkeleton extends StatelessWidget {
  const _HeroSkeleton({
    super.key,
    required this.title,
    required this.meta,
    required this.coverUrl,
    required this.description,
    this.placeholders = true,
  });

  final String title;
  final ExtensionMeta meta;
  final String coverUrl;
  final String description;

  /// Inert CTA/description stand-ins for content the fetch may still
  /// deliver. Off in the fetch-failed phase, where the retry tile replaces
  /// them.
  final bool placeholders;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              key: const Key('skeleton-cover'),
              borderRadius: BorderRadius.circular(10),
              child: coverUrl.isNotEmpty
                  ? Image.network(
                      MiruRequest.proxyUrl(coverUrl).toString(),
                      width: 112,
                      height: 160,
                      fit: BoxFit.cover,
                      errorBuilder: (ctx, _, _) =>
                          const DetailSkeleton(width: 112, height: 160),
                    )
                  : const DetailSkeleton(width: 112, height: 160),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.theme.typography.body.lg.copyWith(
                      fontWeight: FontWeight.w600,
                      fontSize: 20,
                      height: 1.25,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // Same merged secondary row the loaded hero shows —
                  // extension name only; the media type is deliberately
                  // absent, matching content. Favorite-group segments
                  // only exist once [Detial] is up, so they join when
                  // content arrives.
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (meta.icon != null)
                        ExtendedImage.network(
                          MiruRequest.proxyUrl(meta.icon!).toString(),
                          retries: 1,
                          width: 16,
                          height: 16,
                        )
                      else ...[
                        Icon(
                          switch (meta.type) {
                            ExtensionType.manga => FLucideIcons.book,
                            ExtensionType.bangumi => FLucideIcons.film,
                            ExtensionType.fikushon => FLucideIcons.bookText,
                            ExtensionType.all => FLucideIcons.rows3,
                          },
                          size: 14,
                          color: context.theme.colors.mutedForeground,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        meta.name,
                        style: metaStyle(context),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        if (placeholders) ...[
          // Same reference rhythm as content: 24px above the CTA bar, 16px
          // below it (space-y-4 plus the CTA section's pt-2).
          const SizedBox(height: 24),
          // Inert CTA — a single full-width bar matching content's lone
          // two-line Play/Resume button.
          DetailSkeleton(height: 60, borderRadius: 8),
          const SizedBox(height: 16),
        ],
        if (placeholders && description.isEmpty) ...[
          const DetailSkeleton(width: double.infinity, height: 12),
          const SizedBox(height: 6),
          const DetailSkeleton(width: 220, height: 12),
          // Inert Read more row — keeps the placeholder hero's height
          // aligned with content's description + link block.
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'media.read_more'.i18n,
                  style: context.theme.typography.body.xs.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.theme.colors.primary,
                  ),
                ),
                Icon(
                  FLucideIcons.chevronDown,
                  size: 14,
                  color: context.theme.colors.primary,
                ),
              ],
            ),
          ),
        ] else if (description.isNotEmpty) ...[
          Text(
            description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.theme.typography.body.sm.copyWith(
              color: context.theme.colors.mutedForeground,
              height: 1.45,
            ),
          ),
          // Inert Read more row mirroring content's expand toggle.
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'media.read_more'.i18n,
                  style: context.theme.typography.body.xs.copyWith(
                    fontWeight: FontWeight.w600,
                    color: context.theme.colors.primary,
                  ),
                ),
                Icon(
                  FLucideIcons.chevronDown,
                  size: 14,
                  color: context.theme.colors.primary,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// Placeholder for the tracker + cast card row
/// (`MobileTrackersCastSection`): the two half-width summary tiles side by
/// side, both inert. The provider stack and the cast count only join once
/// the data arrives, so this matches content's pre-data shape.
class _TrackersCastSectionSkeleton extends StatelessWidget {
  const _TrackersCastSectionSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _TrackerCardSkeleton()),
        const SizedBox(width: 8),
        Expanded(child: _CastCardSkeleton()),
      ],
    );
  }
}

/// The tracker half of the row: the accent sync icon, the "Tracking"
/// label and the ratio-pill placeholder — the reference's single-line
/// capsule (no subtitle).
class _TrackerCardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return MiruCard(
      child: FTile(
        style: .delta(
          contentStyle: .delta(
            suffixedPadding: EdgeInsetsGeometryDelta.value(
              const EdgeInsets.fromLTRB(12, 12, 10, 12),
            ),
            unsuffixedPadding: EdgeInsetsGeometryDelta.value(
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
        ),
        prefix: Icon(
          FLucideIcons.refreshCw,
          size: 18,
          color: const Color(0xFF02A9FF),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                'tracking.name'.i18n,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.theme.typography.body.xs.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const DetailSkeleton(width: 28, height: 10),
          ],
        ),
        suffix: Icon(
          FLucideIcons.chevronDown,
          size: 16,
          color: colors.mutedForeground,
        ),
      ),
    );
  }
}

/// The cast half of the row: the group icon, the "Cast" label and the
/// count placeholder — the reference's single-line capsule (no
/// subtitle).
class _CastCardSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return MiruCard(
      child: FTile(
        style: .delta(
          contentStyle: .delta(
            suffixedPadding: EdgeInsetsGeometryDelta.value(
              const EdgeInsets.fromLTRB(12, 12, 10, 12),
            ),
            unsuffixedPadding: EdgeInsetsGeometryDelta.value(
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
        ),
        prefix: Icon(
          FLucideIcons.users,
          size: 18,
          color: colors.mutedForeground,
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                'media.cast'.i18n,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.theme.typography.body.xs.copyWith(
                  color: colors.mutedForeground,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const DetailSkeleton(width: 14, height: 10),
          ],
        ),
        suffix: Icon(
          FLucideIcons.chevronDown,
          size: 16,
          color: colors.mutedForeground,
        ),
      ),
    );
  }
}

/// Placeholder for the episode section (`MobileDetailSilverlist`): the
/// group-selector / count / sort label row over the same [FTileGroup]
/// chrome content uses. With [episodeNames] (detail-known phase) the rows
/// carry the real positions, names and episode count; without it, bars
/// stand in and the count reads as a bar.
class _EpisodeListSkeleton extends StatelessWidget {
  const _EpisodeListSkeleton({super.key, this.episodeNames, this.groupTitle});

  final List<String>? episodeNames;
  final String? groupTitle;

  @override
  Widget build(BuildContext context) {
    final names = episodeNames;
    final count = names?.length;
    final rowCount = names == null
        ? 6
        : names.length < 6
        ? names.length
        : 6;
    final colors = context.theme.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: FTileGroup.builder(
        physics: const NeverScrollableScrollPhysics(),
        divider: .full,
        label: Row(
          children: [
            // Section heading + plain-text count, mirroring content.
            // The Expanded heading is the row's only flex child — same
            // flex math as `MobileDetailSilverlist`'s label row, so the
            // skeleton→content swap doesn't reflow.
            Expanded(
              child: Text(
                'detail.chapters'.i18n,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.theme.typography.body.sm.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 6),
            count == null
                ? const DetailSkeleton(width: 24, height: 12)
                : Text(
                    '($count)',
                    style: context.theme.typography.body.xs.copyWith(
                      color: colors.mutedForeground,
                    ),
                  ),
            const SizedBox(width: 8),
            // Group selector stand-in for the loaded page's native
            // FSelect trigger: same [kDetailGroupSelectWidth] box so
            // the swap doesn't move the sort button, inert (no onPress).
            SizedBox(
              width: kDetailGroupSelectWidth,
              child: FButton(
                onPress: null,
                variant: .outline,
                size: .xs,
                mainAxisAlignment: .start,
                style: .delta(
                  contentStyle: .delta(
                    constraints: const BoxConstraints(minHeight: 36),
                  ),
                ),
                suffix: Icon(
                  FLucideIcons.chevronDown,
                  size: 14,
                  color: colors.mutedForeground,
                ),
                child: groupTitle != null
                    ? ConstrainedBox(
                        // Same effective text room as content's 140 px
                        // FSelect trigger (box minus chevron).
                        constraints: const BoxConstraints(maxWidth: 100),
                        child: Text(
                          groupTitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.theme.typography.body.xs.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : const DetailSkeleton(width: 72, height: 12),
              ),
            ),
            const SizedBox(width: 8),
            // 36×36 sort stand-in, pinned right by the Expanded heading
            // exactly like content's sort button.
            FButton.icon(
              onPress: null,
              variant: .outline,
              size: .xs,
              style: .delta(
                iconContentStyle: .delta(
                  constraints: const BoxConstraints(
                    minWidth: 36,
                    minHeight: 36,
                  ),
                ),
              ),
              child: Icon(FLucideIcons.arrowDownNarrowWide),
            ),
          ],
        ),
        tileBuilder: (context, i) {
          final name = names == null || i >= names.length ? null : names[i];
          return FTile(
            // Same compact content padding as the loaded episode tile so
            // the skeleton→content swap doesn't change row heights.
            style: .delta(
              contentStyle: .delta(
                suffixedPadding: EdgeInsetsGeometryDelta.value(
                  const EdgeInsets.fromLTRB(15, 8, 13, 8),
                ),
                titleSpacing: 2,
              ),
            ),
            prefix: SizedBox(
              width: 24,
              child: Text(
                // Same plain zero-padded ordinal as the loaded tile.
                (i + 1).toString().padLeft(2, '0'),
                textAlign: TextAlign.center,
                style: context.theme.typography.body.sm.copyWith(
                  fontWeight: FontWeight.w700,
                  color: colors.mutedForeground,
                ),
              ),
            ),
            title: name == null
                ? const DetailSkeleton(width: 160, height: 12)
                : Text(stripEpisodePrefix(name)),
            suffix: Icon(
              FLucideIcons.arrowDownToLine,
              color: colors.mutedForeground,
            ),
          );
        },
        count: rowCount,
      ),
    );
  }
}
