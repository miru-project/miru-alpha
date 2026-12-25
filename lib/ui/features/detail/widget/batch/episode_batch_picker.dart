import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_list.dart';
import 'package:miru_alpha/ui/features/detail/widget/batch/episode_batch_row.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Choosing by hand: nothing but the list, opened where the user is in it.
/// Holding a row ticks everything from the last tapped one.
class EpisodeBatchPicker extends HookConsumerWidget {
  const EpisodeBatchPicker({
    super.key,
    required this.episodes,
    required this.group,
    required this.history,
    required this.onBack,
    required this.onDownload,
    this.ticked,
  });

  final EpisodeBatchList episodes;
  final int group;
  final List<History> history;
  final VoidCallback onBack;
  final ValueChanged<Set<String>> onDownload;
  final String? ticked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final busy = ref.watch(busyEpisodeKeysProvider(episodes.ref));
    final story = useMemoized(() => episodes.story(group), [group]);
    final open = episodes.open(group, busy);
    final ticks = useState<Set<String>>({?ticked});
    final anchor = useRef<String?>(ticked);
    // Started elsewhere meanwhile: no longer to be ticked.
    final picked = ticks.value.difference(busy.keys);
    final all = open.isNotEmpty && picked.length == open.length;

    final extent = MediaQuery.textScalerOf(context).scale(22) + 30;
    final first = ticked == null
        ? episodes.startIndex(group, history)
        : story.indexWhere((t) => t.key == ticked);
    final controller = useScrollController(
      // One row above, so it doesn't look like the top.
      initialScrollOffset: math.max(0, first - 1) * extent,
    );

    void tap(String key) {
      context.theme.hapticFeedback.selectionClick();
      ticks.value = picked.contains(key)
          ? ({...picked}..remove(key))
          : {...picked, key};
      anchor.value = key;
    }

    void hold(String key) {
      context.theme.hapticFeedback.mediumImpact();
      final to = open.indexOf(key);
      final from = anchor.value == null ? to : open.indexOf(anchor.value!);
      final (a, b) = from < 0
          ? (to, to)
          : (math.min(from, to), math.max(from, to));
      ticks.value = {...picked, ...open.sublist(a, b + 1)};
      anchor.value = key;
    }

    final colors = context.theme.colors;
    return Material(
      color: colors.card,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MediaQuery.heightOf(context) * 0.88,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PickerHeader(
                count: picked.length,
                all: all,
                onBack: onBack,
                onAll: open.isEmpty
                    ? null
                    : () => ticks.value = all ? const {} : open.toSet(),
              ),
              ColoredBox(
                color: colors.border,
                child: const SizedBox(height: 1),
              ),
              Expanded(
                child: ListView.builder(
                  controller: controller,
                  itemExtent: extent,
                  itemCount: story.length,
                  itemBuilder: (_, i) {
                    final target = story[i];
                    return EpisodeBatchRow(
                      target: target,
                      name: episodes.rowName(group, target),
                      ticked: picked.contains(target.key),
                      onTap: () => tap(target.key),
                      onHold: () => hold(target.key),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  kPageGutter,
                  12,
                  kPageGutter,
                  16,
                ),
                child: FButton(
                  prefix: const Icon(FLucideIcons.download),
                  onPress: picked.isEmpty ? null : () => onDownload(picked),
                  child: Text(
                    picked.isEmpty
                        ? 'detail.dl_download'.i18n
                        : 'detail.batch_download'.i18n.fill({
                            'count': '${picked.length}',
                          }),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerHeader extends StatelessWidget {
  const _PickerHeader({
    required this.count,
    required this.all,
    required this.onBack,
    required this.onAll,
  });

  final int count;
  final bool all;
  final VoidCallback onBack;
  final VoidCallback? onAll;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final typography = context.theme.typography;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 44,
            child: FButton.icon(
              variant: .ghost,
              semanticsLabel: 'common.back'.i18n,
              onPress: onBack,
              child: const Icon(FLucideIcons.chevronLeft, size: 22),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    count == 0
                        ? 'detail.batch_choose_title'.i18n
                        : 'download.selected_count'.i18n.fill({
                            'count': '$count',
                          }),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: typography.body.md.copyWith(
                      color: colors.foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  'detail.batch_range_hint'.i18n,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: typography.body.xs.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          FButton(
            variant: .ghost,
            mainAxisSize: .min,
            onPress: onAll,
            child: Text(all ? 'detail.batch_clear'.i18n : 'common.all'.i18n),
          ),
        ],
      ),
    );
  }
}
