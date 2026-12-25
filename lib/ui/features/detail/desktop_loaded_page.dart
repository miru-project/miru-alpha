import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/skeleton/desktop_detail_skeleton.dart';
import 'package:miru_alpha/ui/features/detail/widget/index.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Desktop detail body: hero over episodes | tracking (sticky) + cast.
/// Notifier loading → same-shape skeleton fed with the fetched [detail];
/// notifier error → hero stays (playback greyed) + source-named retry.
class DesktopLoadedPage extends ConsumerWidget {
  const DesktopLoadedPage({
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
    return DetailSection<Detail>(
      detailPr: detailPr,
      selector: (s) => s.detailInfo != null
          ? MiruCoreEndpoint.detailFromProto(s.detailInfo!)
          : detail,
      skeletonBuilder: (_) =>
          DesktopDetailSkeletonContent(meta: meta, detail: detail),
      errorBuilder: (_, state) => DesktopDetailLayout(
        hero: (compact) => DesktopDetailHero(
          detail: detail,
          meta: meta,
          detailUrl: detailUrl,
          detailPr: detailPr,
          compact: compact,
          playbackEnabled: false,
        ),
        main: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DetailRetryTile(
              title: 'detail.failed_on_source'.i18n.fill({'source': meta.name}),
              onRetry: () => ref.read(detailPr.notifier).retry(),
            ),
            const SizedBox(height: DesktopDetailSpacing.block),
            DetailErrorTrace(
              error: state.lastError,
              stackTrace: state.lastErrorStack,
            ),
          ],
        ),
        side: const SizedBox.shrink(),
      ),
      content: (_, d) => DesktopDetailLayout(
        hero: (compact) => DesktopDetailHero(
          detail: d,
          meta: meta,
          detailUrl: detailUrl,
          detailPr: detailPr,
          compact: compact,
        ),
        main: DesktopDetailEpisodes(
          detail: d,
          meta: meta,
          detailUrl: detailUrl,
          detailPr: detailPr,
        ),
        sticky: DesktopTrackingGroup(
          detail: d,
          meta: meta,
          detailUrl: detailUrl,
          detailPr: detailPr,
        ),
        stickyBar: (reveal) => DesktopTrackingBar(
          detail: d,
          meta: meta,
          detailUrl: detailUrl,
          detailPr: detailPr,
          onReveal: reveal,
        ),
        side: DesktopCastGroup(detailPr: detailPr, mediaTitle: d.title),
      ),
    );
  }
}
