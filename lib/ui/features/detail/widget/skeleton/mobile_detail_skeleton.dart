import 'package:flutter/widgets.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_section.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton/detail_preview.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton/mobile_hero_skeleton.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton/episode_list_skeleton.dart';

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
    this.preview = const DetailPreview(),
    this.detail,
    this.controller,
    this.fetchError,
    this.fetchStack,
    this.onFetchRetry,
  });
  final ExtensionMeta meta;
  final DetailPreview preview;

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

  /// Null until known: a bar stands in, not the source's name.
  String? get _title {
    final title = detail?.title.trim() ?? '';
    return title.isNotEmpty ? title : preview.title;
  }

  String get _coverUrl {
    final cover = detail?.cover?.trim() ?? '';
    return cover.isNotEmpty ? cover : preview.cover ?? '';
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
                MobileHeroSkeleton(
                  key: const Key('skeleton-hero'),
                  title: _title,
                  meta: meta,
                  coverUrl: _coverUrl,
                  coverPending: detail == null && !failed,
                  placeholders: !failed,
                ),
                const SizedBox(height: 12),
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
                            // Two lines of synopsis.
                            const DetailSkeleton(height: 14),
                            const SizedBox(height: 9),
                            const DetailSkeleton(width: 220, height: 14),
                            const SizedBox(height: 14),
                            // Tracking and Cast.
                            Row(
                              spacing: 8,
                              children: [
                                const Expanded(
                                  child: DetailSkeleton(
                                    height: 56,
                                    borderRadius: 8,
                                  ),
                                ),
                                if (meta.type == ExtensionType.bangumi)
                                  const Expanded(
                                    child: DetailSkeleton(
                                      height: 56,
                                      borderRadius: 8,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            const EpisodeListSkeleton(
                              key: Key('skeleton-episodes'),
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
