import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:flutter/widgets.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_menu.dart';

/// Long-press menu, and what the download glyph opens once there is a
/// download. A row that is playing or loading has nothing to play or mark:
/// the player would write over it.
List<ContextMenuAction> episodeRowActions(
  BuildContext context,
  WidgetRef ref, {
  required MobileDetailTile row,
  required EpisodeDownload dl,
  required VoidCallback open,
}) {
  final h = row.history;
  final finished = h != null && isHistoryFinished(h);
  final resumable = h != null && !finished && historyProgress(h) > 0;
  final active = row.selected || row.status == EpisodeTileStatus.resolving;
  final provider = row.detailPr;
  return [
    if (!active)
      ContextMenuAction(
        label: resumable ? 'home.resume'.i18n : 'detail.dl_open'.i18n,
        detail: resumable ? historyProgressLabel(h) : null,
        icon: FLucideIcons.play,
        onPress: open,
      ),
    if (!active && provider != null)
      ContextMenuAction(
        label: _markLabel(row, 'mark', watched: !finished),
        icon: finished ? FLucideIcons.eyeOff : FLucideIcons.eye,
        onPress: () =>
            _setWatched(row, ref.read(provider.notifier), watched: !finished),
      ),
    if (row.onSelect case final onSelect?
        when dl.phase == EpisodeDownloadPhase.none)
      ContextMenuAction(
        label: 'common.select'.i18n,
        icon: FLucideIcons.squareCheck,
        onPress: onSelect,
      ),
    ...episodeDownloadActions(context, ref, target: row.download, d: dl),
  ];
}

/// `mark_watched`, `marked_unread` …: videos are watched, the rest is read.
String _markLabel(MobileDetailTile row, String verb, {required bool watched}) {
  final state = row.meta.type == ExtensionType.bangumi ? 'watched' : 'read';
  return 'detail.${verb}_${watched ? '' : 'un'}$state'.i18n;
}

void _setWatched(
  MobileDetailTile row,
  Detial notifier, {
  required bool watched,
}) {
  final previous = row.history;
  final entry =
      previous ??
      History(
        title: row.detail.title,
        package: row.meta.packageName,
        type: row.meta.type.name,
        episodeGroupId: row.selectedGpIndex,
        episodeId: row.idx,
        progress: 0,
        totalProgress: 0,
        cover: row.detail.cover,
        episodeTitle: row.item.name,
        url: row.item.url,
        detailUrl: row.detailUrl,
        date: DateTime.now(),
      );
  final undo = notifier.setWatched(
    entry,
    previous: previous,
    watched: watched,
    onFailed: () => showSimpleToast('detail.mark_failed'.i18n),
  );
  showUndoToast(
    title: _markLabel(row, 'marked', watched: watched),
    icon: watched ? FLucideIcons.eye : FLucideIcons.eyeOff,
    onUndo: undo,
  );
}
