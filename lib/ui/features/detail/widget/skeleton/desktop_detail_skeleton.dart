import 'package:flutter/widgets.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/desktop_detail_layout.dart';
import 'package:miru_alpha/ui/features/detail/widget/desktop_detail_hero.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_cover.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_section.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton/detail_preview.dart';

/// Desktop skeleton: same [DesktopDetailLayout] frame as the loaded page.
/// Route phase: tapped card's title/cover real; detail-known phase
/// ([detail]): real title, cover, description and episode names.
class DesktopDetailSkeletonContent extends StatelessWidget {
  const DesktopDetailSkeletonContent({
    super.key,
    required this.meta,
    this.preview = const DetailPreview(),
    this.detail,
  });
  final ExtensionMeta meta;
  final DetailPreview preview;
  final Detail? detail;

  String get _title {
    final title = detail?.title ?? '';
    return title.isNotEmpty ? title : preview.title ?? meta.name;
  }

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
            DetailCover(
              url: detail?.cover ?? preview.cover ?? '',
              width: w,
              height: w * 1.5,
              pending: detail == null,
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
