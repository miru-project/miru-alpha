import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/ui/core/widget/context_menu.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_actions.dart';

/// Every action [d] allows, for the lifted menu (mobile) and the popover /
/// right-click menus (desktop). [onLeave] runs before a jump to another page
/// (closes a hosting dialog).
List<ContextMenuAction> episodeDownloadActions(
  BuildContext context,
  WidgetRef ref, {
  required EpisodeDownloadTarget target,
  required EpisodeDownload d,
  VoidCallback? onLeave,
}) {
  final task = d.task;
  final saved = d.saved;
  return [
    if (d.phase == EpisodeDownloadPhase.none)
      ContextMenuAction(
        label: 'detail.dl_download'.i18n,
        icon: FLucideIcons.arrowDownToLine,
        onPress: () => EpisodeDownloadActions.start(context, ref, target),
      ),
    if (task != null &&
        (d.phase == EpisodeDownloadPhase.downloading ||
            d.phase == EpisodeDownloadPhase.queued))
      ContextMenuAction(
        label: 'detail.dl_pause'.i18n,
        icon: FLucideIcons.pause,
        onPress: () => EpisodeDownloadActions.pause(context, ref, task),
      ),
    if (task != null && d.phase == EpisodeDownloadPhase.paused)
      ContextMenuAction(
        label: 'detail.dl_resume'.i18n,
        icon: FLucideIcons.circlePlay,
        onPress: () => EpisodeDownloadActions.resume(context, ref, task),
      ),
    if (task != null && d.phase == EpisodeDownloadPhase.failed)
      ContextMenuAction(
        label: 'detail.dl_retry'.i18n,
        icon: FLucideIcons.rotateCw,
        detail: task.error.isEmpty ? null : task.error,
        onPress: () => EpisodeDownloadActions.retry(ref, task),
      ),
    if (d.phase != EpisodeDownloadPhase.none &&
        d.phase != EpisodeDownloadPhase.preparing)
      ContextMenuAction(
        label: 'detail.dl_show'.i18n,
        icon: FLucideIcons.listVideo,
        onPress: () {
          onLeave?.call();
          EpisodeDownloadActions.showInDownloads(context, target, d);
        },
      ),
    if (task != null && d.inFlight)
      ContextMenuAction(
        label: 'detail.dl_cancel'.i18n,
        icon: FLucideIcons.x,
        onPress: () => EpisodeDownloadActions.cancel(context, ref, task),
        destructive: true,
      ),
    if (saved != null)
      ContextMenuAction(
        label: 'detail.dl_remove'.i18n,
        icon: FLucideIcons.trash2,
        onPress: () =>
            EpisodeDownloadActions.remove(context, ref, target, saved),
        destructive: true,
      ),
  ];
}

/// [episodeDownloadActions] as forui menu items; [onOpen] adds a leading
/// "Play" (right-click menus).
List<FItemGroup> episodeDownloadMenu(
  BuildContext context,
  WidgetRef ref, {
  required EpisodeDownloadTarget target,
  required EpisodeDownload d,
  required VoidCallback close,
  VoidCallback? onOpen,
  VoidCallback? onLeave,
}) {
  return [
    if (onOpen != null)
      FItemGroup(
        children: contextMenuItems(context, [
          ContextMenuAction(
            label: 'detail.dl_open'.i18n,
            icon: FLucideIcons.play,
            onPress: onOpen,
          ),
        ], close: close),
      ),
    FItemGroup(
      children: contextMenuItems(
        context,
        episodeDownloadActions(
          context,
          ref,
          target: target,
          d: d,
          onLeave: onLeave,
        ),
        close: close,
      ),
    ),
  ];
}
