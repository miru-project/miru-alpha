import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_cover.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_section.dart';
import 'package:miru_alpha/ui/features/detail/widget/hero/mobile_detail_hero.dart';

/// Hero skeleton: the real cover beside the real title / merged meta row,
/// then the inert full-width CTA bar and the description with its Read
/// more row below — mirrors `MobileDetailHero`, drawing real text wherever
/// the data already exists (the fetched description at the detail-known
/// phase).
class MobileHeroSkeleton extends StatelessWidget {
  const MobileHeroSkeleton({
    super.key,
    required this.title,
    required this.meta,
    required this.coverUrl,
    required this.coverPending,
    this.placeholders = true,
  });

  final String? title;
  final ExtensionMeta meta;
  final String coverUrl;
  final bool coverPending;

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
            DetailCover(
              key: const Key('skeleton-cover'),
              url: coverUrl,
              width: kMobileCoverSize.width,
              height: kMobileCoverSize.height,
              pending: coverPending,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title case final title?)
                    Text(
                      title,
                      textHeightBehavior: const TextHeightBehavior(
                        applyHeightToFirstAscent: false,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.theme.typography.body.lg.copyWith(
                        fontWeight: FontWeight.w600,
                        fontSize: 20,
                        height: 1.25,
                        letterSpacing: -0.2,
                      ),
                    )
                  else if (placeholders)
                    // One title line: 20 × 1.25.
                    const SizedBox(
                      height: 25,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: DetailSkeleton(width: 150, height: 18),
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
                      DetailSourceIcon(meta: meta),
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
          const SizedBox(height: 16),
          // Play.
          const DetailSkeleton(height: 56, borderRadius: 8),
        ],
      ],
    );
  }
}
