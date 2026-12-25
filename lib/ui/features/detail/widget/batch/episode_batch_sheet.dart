import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/provider/download/episode_batch_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_list.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_options.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_picker.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Downloads several episodes: pick an amount and press Download, or choose
/// them by hand. [ticked] goes straight to choosing, with that one ticked.
Future<void> showEpisodeBatchSheet(
  BuildContext context, {
  required EpisodeBatchList episodes,
  required DetialProvider detailPr,
  required int group,
  String? ticked,
}) => showFSheet<void>(
  context: context,
  side: .btt,
  // Own height below; the default ratio would clip the picker.
  mainAxisMaxRatio: null,
  builder: (_) => EpisodeBatchSheet(
    episodes: episodes,
    detailPr: detailPr,
    group: group,
    ticked: ticked,
  ),
);

class EpisodeBatchSheet extends HookConsumerWidget {
  const EpisodeBatchSheet({
    super.key,
    required this.episodes,
    required this.detailPr,
    required this.group,
    this.ticked,
  });

  final EpisodeBatchList episodes;
  final DetialProvider detailPr;
  final int group;
  final String? ticked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final group = useState(this.group);
    final choosing = useState(ticked != null);
    final quality = useState(
      MiruSettings.getSetting<String>(SettingKey.downloadQuality) ?? '',
    );
    final history = ref.watch(detailPr.select((s) => s.historyList));

    Future<void> download(Set<String> keys) async {
      context.theme.hapticFeedback.mediumImpact();
      final ok = await ref
          .read(episodeBatchProvider(episodes.ref).notifier)
          .add(episodes.downloads(keys), quality: quality.value);
      // Held by the network policy, already said: the choice stays open.
      if (ok && context.mounted) Navigator.of(context).pop();
    }

    return PopScope(
      // System back returns to the amounts first.
      canPop: !choosing.value || ticked != null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) choosing.value = false;
      },
      child: choosing.value
          ? EpisodeBatchPicker(
              episodes: episodes,
              group: group.value,
              history: history,
              ticked: ticked,
              onBack: ticked == null
                  ? () => choosing.value = false
                  : () => Navigator.of(context).pop(),
              onDownload: download,
            )
          : EpisodeBatchOptions(
              episodes: episodes,
              group: group.value,
              onGroup: (g) => group.value = g,
              history: history,
              quality: quality.value,
              onQuality: (q) => quality.value = q,
              onChoose: () => choosing.value = true,
              onDownload: download,
            ),
    );
  }
}
