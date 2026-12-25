import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/batch_quality_select.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_list.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_hub_widgets.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';

/// How many to download: the usual amounts as radio rows, one Download
/// button. The first is chosen already, so the common case is two taps.
class EpisodeBatchOptions extends HookConsumerWidget {
  const EpisodeBatchOptions({
    super.key,
    required this.episodes,
    required this.group,
    required this.onGroup,
    required this.history,
    required this.quality,
    required this.onQuality,
    required this.onChoose,
    required this.onDownload,
  });

  final EpisodeBatchList episodes;
  final int group;
  final ValueChanged<int> onGroup;
  final List<History> history;
  final String quality;
  final ValueChanged<String> onQuality;
  final VoidCallback onChoose;
  final ValueChanged<Set<String>> onDownload;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(busyEpisodeKeysProvider(episodes.ref));
    final choices = episodes.choices(group, busy, history);
    final index = useState(0);
    final chosen = choices.isEmpty
        ? null
        : choices[math.min(index.value, choices.length - 1)];
    final groups = episodes.groups;

    return HubSheetScaffold(
      title: episodes.isVideo
          ? 'detail.batch_start'.i18n
          : 'detail.batch_start_chapters'.i18n,
      subtitle: null,
      onClose: () => Navigator.of(context).pop(),
      footer: FButton(
        prefix: const Icon(FLucideIcons.download),
        onPress: chosen == null ? null : () => onDownload(chosen.keys.toSet()),
        child: Text(
          chosen == null
              ? 'detail.dl_download'.i18n
              : 'detail.batch_download'.i18n.fill({
                  'count': '${chosen.keys.length}',
                }),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (groups.length > 1)
            FSelect<int>.rich(
              control: .lifted(
                value: group,
                onChange: (v) {
                  if (v != null) onGroup(v);
                },
              ),
              format: (v) => groups[v].title,
              children: [
                for (final (i, g) in groups.indexed)
                  FSelectItem(title: Text(g.title), value: i),
              ],
            ),
          FTileGroup(
            divider: .full,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final (i, choice) in choices.indexed)
                _choice(
                  context,
                  choice,
                  on: identical(choice, chosen),
                  onPress: () => index.value = i,
                ),
              FTile(
                prefix: Icon(
                  FLucideIcons.listChecks,
                  size: 20,
                  color: context.theme.colors.mutedForeground,
                ),
                title: Text('detail.batch_choose'.i18n),
                suffix: const Icon(FLucideIcons.chevronRight),
                onPress: () {
                  context.theme.hapticFeedback.selectionClick();
                  onChoose();
                },
              ),
            ],
          ),
          // Pages have no quality.
          if (episodes.isVideo)
            BatchQualitySelect(value: quality, onChange: onQuality),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  FTile _choice(
    BuildContext context,
    EpisodeBatchChoice choice, {
    required bool on,
    required VoidCallback onPress,
  }) {
    final colors = context.theme.colors;
    return FTile(
      selected: on,
      prefix: Icon(
        on ? FLucideIcons.circleDot : FLucideIcons.circle,
        size: 20,
        color: on ? colors.primaryInk : colors.mutedForeground,
      ),
      title: Text(choice.label),
      subtitle: Text(
        choice.range,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      details: Text('${choice.keys.length}'),
      onPress: () {
        context.theme.hapticFeedback.selectionClick();
        onPress();
      },
    );
  }
}
