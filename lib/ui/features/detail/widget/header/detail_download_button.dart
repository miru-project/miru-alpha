import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/network.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detail_page_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_list.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Header icon (mobile): downloads several episodes at once. Greyed out when
/// nothing is left to download.
class DetailDownloadButton extends HookConsumerWidget {
  const DetailDownloadButton({
    super.key,
    required this.detail,
    required this.meta,
    required this.detailUrl,
    required this.detailPr,
  });

  /// As fetched; a refresh since then wins.
  final Detail detail;
  final ExtensionMeta meta;
  final String detailUrl;
  final DetialProvider detailPr;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final info = ref.watch(detailPr.select((s) => s.detailInfo));
    final episodes = useMemoized(
      () => EpisodeBatchList(
        detail: info == null ? detail : MiruCoreEndpoint.detailFromProto(info),
        meta: meta,
        detailUrl: detailUrl,
      ),
      [info, detail],
    );
    final group = episodes.clampGroup(
      ref.watch(
        detailPageProviderProvider((
          package: meta.packageName,
          detailUrl: detailUrl,
        )).select((s) => s.epGroupIdx),
      ),
    );
    final any = ref.watch(
      busyEpisodeKeysProvider(episodes.ref)
          .select((busy) => episodes.open(group, busy).isNotEmpty),
    );
    return FButton.icon(
      variant: .ghost,
      semanticsLabel: episodes.isVideo
          ? 'detail.batch_start'.i18n
          : 'detail.batch_start_chapters'.i18n,
      onPress: any
          ? () {
              context.theme.hapticFeedback.selectionClick();
              showEpisodeBatchSheet(
                context,
                episodes: episodes,
                detailPr: detailPr,
                group: group,
              );
            }
          : null,
      child: Icon(
        FLucideIcons.download,
        size: 20,
        color: context.theme.colors.foreground.withValues(alpha: any ? 1 : 0.4),
      ),
    );
  }
}
