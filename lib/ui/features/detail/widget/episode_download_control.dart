/// Episode download control shared by the mobile tile, the watch episode list
/// and the desktop list row / grid cell: one state glyph, one action menu.
library;

import 'dart:math' as math;

import 'package:forui_hooks/forui_hooks.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:miru_alpha/ui/features/detail/widget/download_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/core/log.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';

/// Episode lists: no slide-across press. The group recognizer only sees
/// FTappables, so a held or drifting press on a row's download button fell
/// through to the row and opened the episode.
FTileGroupStyleDelta get episodeTileGroupStyle =>
    .delta(slideableTiles: .delta([.base(false)]));

/// What one episode downloads as: the identity every action needs.
@immutable
class EpisodeDownloadTarget {
  const EpisodeDownloadTarget({
    required this.meta,
    required this.detailTitle,
    required this.groupTitle,
    required this.detailUrl,
    required this.episode,
  });

  final ExtensionMeta meta;
  final String detailTitle;
  final String? groupTitle;
  final String detailUrl;
  final ExtensionEpisode episode;

  String get key => episodeTaskKey(meta.packageName, groupTitle, episode.name);

  EpisodeRef get ref =>
      (package: meta.packageName, detailUrl: detailUrl, key: key);

  DetailRef get detailRef => (package: meta.packageName, detailUrl: detailUrl);

  DownloadTarget get download => DownloadTarget(
    meta: meta,
    title: '$detailTitle-${groupTitle ?? ''}-${episode.name}',
    detailUrl: detailUrl,
    watchUrl: episode.url,
    rowKey: key,
  );
}

/// Status phrase for subtitles / details; null when there is nothing to say.
String? episodeDownloadLabel(EpisodeDownload d) {
  String pct() => '${((d.fraction ?? 0) * 100).round()}%';
  return switch (d.phase) {
    EpisodeDownloadPhase.none => null,
    EpisodeDownloadPhase.preparing => 'detail.dl_preparing'.i18n,
    EpisodeDownloadPhase.queued => 'detail.dl_queued'.i18n,
    EpisodeDownloadPhase.downloading =>
      d.fraction == null
          ? 'download.downloading'.i18n
          : 'detail.dl_downloading'.i18n.fill({'percent': pct()}),
    EpisodeDownloadPhase.converting => 'detail.dl_converting'.i18n,
    EpisodeDownloadPhase.paused => 'detail.dl_paused'.i18n.fill({
      'percent': pct(),
    }),
    EpisodeDownloadPhase.failed => 'detail.dl_failed'.i18n,
    EpisodeDownloadPhase.downloaded => 'media.downloaded'.i18n,
  };
}

abstract final class EpisodeDownloadActions {
  /// Queues the episode: pages directly, video through the sheet.
  static Future<void> start(
    BuildContext context,
    WidgetRef ref,
    EpisodeDownloadTarget t,
  ) async {
    final notifier = ref.read(downloadProvider.notifier);
    final target = t.download;
    notifier.startPreparing(t.key);
    try {
      int? taskId;
      if (target.isPageDownload) {
        final provider = downloadSheetControllerProvider(target);
        taskId = await ref.read(provider.notifier).downloadPagesDirectly();
      } else {
        taskId = await showDownloadSheet(context: context, target: target);
      }
      if (!context.mounted) return;
      // null = dismissed; -1 = held by the network policy (already toasted)
      if (taskId == null || taskId < 0) return;
      showSimpleToast('media.download_started'.i18n);
    } catch (e) {
      logger.severe('Failed to start download: $e');
      if (!context.mounted) return;
      showSimpleToast('${'media.failed_to_start_download'.i18n}: $e');
    } finally {
      notifier.finishPreparing(t.key);
    }
  }

  static Future<void> _act(
    BuildContext context,
    WidgetRef ref,
    proto.DownloadProgress task,
    proto.DownloadAction action,
  ) => ref
      .read(downloadProvider.notifier)
      .sendAction(context, '${task.taskId}', action);

  static Future<void> pause(
    BuildContext c,
    WidgetRef r,
    proto.DownloadProgress t,
  ) => _act(c, r, t, proto.DownloadAction.PAUSE);

  static Future<void> resume(
    BuildContext c,
    WidgetRef r,
    proto.DownloadProgress t,
  ) => _act(c, r, t, proto.DownloadAction.RESUME);

  static Future<void> cancel(
    BuildContext c,
    WidgetRef r,
    proto.DownloadProgress t,
  ) => _act(c, r, t, proto.DownloadAction.CANCEL);

  static Future<void> retry(WidgetRef ref, proto.DownloadProgress t) =>
      ref.read(downloadProvider.notifier).retryFailedTask(t);

  /// Confirms, then deletes the file + record. Reading progress is kept.
  static Future<void> remove(
    BuildContext context,
    WidgetRef ref,
    EpisodeDownloadTarget t,
    proto.Download saved,
  ) async {
    final ok = await showFDialog<bool>(
      context: context,
      builder: (context, style, animation) => MiruDialog(
        animation: animation,
        title: Text('detail.dl_remove_title'.i18n),
        body: Text(
          'detail.dl_remove_body'.i18n.fill({'title': t.episode.name}),
        ),
        actions: [
          FButton(
            variant: .destructive,
            onPress: () => Navigator.of(context).pop(true),
            child: Text('detail.dl_remove'.i18n),
          ),
          FButton(
            variant: .outline,
            onPress: () => Navigator.of(context).pop(false),
            child: Text('common.cancel'.i18n),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final removed = await ref
        .read(downloadProvider.notifier)
        .removeHistoryEntry(saved, deleteFile: true);
    ref.invalidate(detailDownloadsProvider(t.detailRef));
    if (removed) showSimpleToast('detail.dl_removed'.i18n);
  }

  /// Queue for live tasks, the series' offline page for downloaded ones.
  static void showInDownloads(
    BuildContext context,
    EpisodeDownloadTarget t,
    EpisodeDownload d,
  ) {
    if (d.isDownloaded) {
      context.push(
        Uri(
          path: '/home/download/library/series',
          queryParameters: {
            'package': t.meta.packageName,
            'detailUrl': t.detailUrl,
            'title': t.detailTitle,
          },
        ).toString(),
      );
    } else {
      context.push(
        d.phase == EpisodeDownloadPhase.failed
            ? '/home/download/queue?tab=attention'
            : '/home/download/queue',
      );
    }
  }
}

/// Action groups for [d]; [onOpen] adds a leading "Play" (context menus),
/// [onLeave] runs before a jump to another page (closes a hosting dialog).
List<FItemGroup> episodeDownloadMenu(
  BuildContext context,
  WidgetRef ref, {
  required EpisodeDownloadTarget target,
  required EpisodeDownload d,
  required VoidCallback close,
  VoidCallback? onOpen,
  VoidCallback? onLeave,
}) {
  final colors = context.theme.colors;
  FItem item(
    IconData icon,
    String label,
    VoidCallback onPress, {
    bool destructive = false,
    String? subtitle,
  }) => FItem(
    prefix: Icon(icon, color: destructive ? colors.destructive : null),
    title: Text(
      label,
      style: destructive ? TextStyle(color: colors.destructive) : null,
    ),
    subtitle: subtitle == null
        ? null
        : Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
    onPress: () {
      close();
      onPress();
    },
  );
  final task = d.task;
  final saved = d.saved;
  return [
    if (onOpen != null)
      FItemGroup(
        children: [item(FLucideIcons.play, 'detail.dl_open'.i18n, onOpen)],
      ),
    FItemGroup(
      children: [
        if (d.phase == EpisodeDownloadPhase.none)
          item(
            FLucideIcons.arrowDownToLine,
            'detail.dl_download'.i18n,
            () => EpisodeDownloadActions.start(context, ref, target),
          ),
        if (task != null &&
            (d.phase == EpisodeDownloadPhase.downloading ||
                d.phase == EpisodeDownloadPhase.queued))
          item(
            FLucideIcons.pause,
            'detail.dl_pause'.i18n,
            () => EpisodeDownloadActions.pause(context, ref, task),
          ),
        if (task != null && d.phase == EpisodeDownloadPhase.paused)
          item(
            FLucideIcons.play,
            'detail.dl_resume'.i18n,
            () => EpisodeDownloadActions.resume(context, ref, task),
          ),
        if (task != null && d.phase == EpisodeDownloadPhase.failed)
          item(
            FLucideIcons.rotateCw,
            'detail.dl_retry'.i18n,
            () => EpisodeDownloadActions.retry(ref, task),
            subtitle: task.error.isEmpty ? null : task.error,
          ),
        if (d.phase != EpisodeDownloadPhase.none &&
            d.phase != EpisodeDownloadPhase.preparing)
          item(FLucideIcons.listVideo, 'detail.dl_show'.i18n, () {
            onLeave?.call();
            EpisodeDownloadActions.showInDownloads(context, target, d);
          }),
        if (task != null && d.inFlight)
          item(
            FLucideIcons.x,
            'detail.dl_cancel'.i18n,
            () => EpisodeDownloadActions.cancel(context, ref, task),
            destructive: true,
          ),
        if (saved != null)
          item(
            FLucideIcons.trash2,
            'detail.dl_remove'.i18n,
            () => EpisodeDownloadActions.remove(context, ref, target, saved),
            destructive: true,
          ),
      ],
    ),
  ];
}

/// State glyph: arrow (none), spinner (preparing), clock (queued), progress
/// ring (downloading / paused / converting), alert (failed), filled
/// down-arrow (saved).
class EpisodeDownloadGlyph extends StatelessWidget {
  const EpisodeDownloadGlyph({super.key, required this.d, this.size = 18});

  final EpisodeDownload d;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final Widget child = switch (d.phase) {
      EpisodeDownloadPhase.none => Icon(
        FLucideIcons.arrowDownToLine,
        size: size,
        color: colors.mutedForeground,
      ),
      EpisodeDownloadPhase.preparing => SizedBox.square(
        dimension: size * 0.85,
        child: const FCircularProgress(),
      ),
      EpisodeDownloadPhase.queued => Icon(
        FLucideIcons.clock,
        size: size,
        color: colors.mutedForeground,
      ),
      EpisodeDownloadPhase.downloading ||
      EpisodeDownloadPhase.converting ||
      EpisodeDownloadPhase.paused => _Ring(
        size: size,
        value: d.fraction,
        paused: d.phase == EpisodeDownloadPhase.paused,
      ),
      EpisodeDownloadPhase.failed => Icon(
        FLucideIcons.circleAlert,
        size: size,
        color: colors.destructive,
      ),
      // not a check: a check means "watched" on every episode surface
      EpisodeDownloadPhase.downloaded => Icon(
        FLucideIcons.circleArrowDown,
        size: size,
        color: colors.primary,
      ),
    };
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: KeyedSubtree(key: ValueKey(d.phase), child: child),
    );
  }
}

/// Determinate ring; animates between reported fractions.
class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.value, required this.paused});

  final double size;
  final double? value;
  final bool paused;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: value ?? 0),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        builder: (context, v, _) => CustomPaint(
          painter: _RingPainter(
            value: v,
            track: colors.border,
            fill: paused ? colors.mutedForeground : colors.primary,
          ),
          child: Center(
            child: paused
                ? Icon(
                    FLucideIcons.pause,
                    size: size * 0.45,
                    color: colors.mutedForeground,
                  )
                : Container(
                    width: size * 0.28,
                    height: size * 0.28,
                    decoration: BoxDecoration(
                      color: colors.primary,
                      borderRadius: BorderRadius.circular(1.5),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.value, required this.track, required this.fill});

  final double value;
  final Color track;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 2.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        paint..color = fill,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.track != track || old.fill != fill;
}

/// Download phrase in a row's details (live: rebuilds on progress only).
class EpisodeDownloadStatusText extends ConsumerWidget {
  const EpisodeDownloadStatusText({
    super.key,
    required this.target,
    this.lead = false,
  });

  final EpisodeDownloadTarget target;

  /// Prefix a separator after the read status.
  final bool lead;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(episodeDownloadProvider(target.ref));
    final label = episodeDownloadLabel(d);
    if (label == null) return const SizedBox.shrink();
    final colors = context.theme.colors;
    return Text(
      lead ? '·  $label' : label,
      style: TextStyle(
        color: switch (d.phase) {
          EpisodeDownloadPhase.failed => colors.destructive,
          EpisodeDownloadPhase.downloading ||
          EpisodeDownloadPhase.downloaded => colors.primary,
          _ => null,
        },
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

/// Glyph button: download when idle, otherwise the action menu. Absorbs its
/// own tap so a row's onPress never fires underneath.
class EpisodeDownloadButton extends HookConsumerWidget {
  const EpisodeDownloadButton({
    super.key,
    required this.target,
    this.extent = 44,
    this.glyph = 18,
    this.onLeave,
  });

  final EpisodeDownloadTarget target;

  /// Hit box (44 touch, 32 desktop).
  final double extent;
  final double glyph;

  /// Runs before a menu action opens another page.
  final VoidCallback? onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(episodeDownloadProvider(target.ref));
    final controller = useFPopoverController();
    final label = d.phase == EpisodeDownloadPhase.none
        ? 'detail.dl_download'.i18n
        : episodeDownloadLabel(d) ?? '';
    return FPopoverMenu(
      control: .managed(controller: controller),
      menuAnchor: .topRight,
      childAnchor: .bottomRight,
      menu: episodeDownloadMenu(
        context,
        ref,
        target: target,
        d: d,
        close: controller.hide,
        onLeave: onLeave,
      ),
      child: Semantics(
        button: true,
        label: label,
        child: FTooltip(
          tipBuilder: (_, _) => Text(label),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: switch (d.phase) {
              EpisodeDownloadPhase.preparing => () {},
              EpisodeDownloadPhase.none => () => EpisodeDownloadActions.start(
                context,
                ref,
                target,
              ),
              _ => controller.toggle,
            },
            child: SizedBox.square(
              dimension: extent,
              child: Center(
                child: EpisodeDownloadGlyph(d: d, size: glyph),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
