import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/features/download/desktop/desktop_downloads_model.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_queue_actions.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_downloads_split.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/download_rate.dart';

/// Everything a row reads besides its entry.
class QueueRowData {
  const QueueRowData({
    required this.running,
    required this.slots,
    required this.rates,
    required this.covers,
    required this.sources,
    required this.onOpenTitle,
  });

  final List<QueueEntry> running;
  final int slots;
  final Map<int, DownloadRate> rates;
  final Map<String, String> covers;

  /// Package to extension name.
  final Map<String, String> sources;
  final ValueChanged<QueueEntry> onOpenTitle;
}

/// The queue in the user's order; a press opens the title's episodes.
class DesktopQueueView extends HookConsumerWidget {
  const DesktopQueueView({
    super.key,
    required this.entries,
    required this.data,
    this.initial,
  });

  final List<QueueEntry> entries;
  final QueueRowData data;

  /// Entry id opened first.
  final String? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = useState(initial);
    final actions = QueueActions(context, ref);
    final chosen = entries.where((e) => e.id == picked.value).firstOrNull;
    return DownloadsSplit(
      picked: chosen != null,
      list: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.only(bottom: 32),
            sliver: SliverReorderableList(
              itemCount: entries.length,
              onReorderStart: (_) => actions.dragging(true),
              onReorderEnd: (_) => actions.dragging(false),
              onReorderItem: (from, to) => actions.reorder(
                [...entries]
                  ..removeAt(from)
                  ..insert(to, entries[from]),
              ),
              proxyDecorator: (child, _, _) => DecoratedBox(
                decoration: BoxDecoration(
                  color: context.theme.colors.secondary,
                  borderRadius: context.theme.style.borderRadius.md,
                ),
                child: child,
              ),
              itemBuilder: (context, i) => DesktopQueueRow(
                key: ValueKey(entries[i].id),
                entry: entries[i],
                index: i,
                data: data,
                actions: actions,
                movable: entries.length > 1,
                selected: entries[i].id == chosen?.id,
                onPress: () => picked.value = entries[i].id == chosen?.id
                    ? null
                    : entries[i].id,
              ),
            ),
          ),
        ],
      ),
      detail: (context, wide) => _QueueDetail(
        key: ValueKey(chosen!.id),
        entry: chosen,
        canRaise: chosen.id != entries.first.id,
        data: data,
        actions: actions,
        wide: wide,
        onClose: () => picked.value = null,
      ),
    );
  }
}

class DesktopQueueRow extends StatelessWidget {
  const DesktopQueueRow({
    super.key,
    required this.entry,
    required this.index,
    required this.data,
    required this.actions,
    required this.movable,
    required this.selected,
    required this.onPress,
  });

  final QueueEntry entry;
  final int index;
  final QueueRowData data;
  final QueueActions actions;
  final bool movable;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return FContextMenu(
      menuBuilder: (_, controller, _) => _queueMenu(
        context,
        entry: entry,
        data: data,
        actions: actions,
        canRaise: index > 0,
        close: controller.hide,
      ),
      child: FItem.raw(
        selected: selected,
        style: const .delta(
          padding: .value(EdgeInsets.zero),
          rawContentStyle: .delta(padding: .value(.all(8))),
        ),
        onPress: onPress,
        child: Row(
          children: [
            if (movable)
              ReorderableDragStartListener(
                index: index,
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: FTooltip(
                    tipBuilder: (_, _) => Text('download.drag_to_reorder'.i18n),
                    // the hold belongs to the drag
                    longPress: false,
                    child: SizedBox(
                      width: 24,
                      height: 60,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Icon(
                          FLucideIcons.gripVertical,
                          size: 16,
                          color: colors.mutedForeground,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            DownloadCover(
              url: data.covers[entry.id] ?? '',
              title: entry.title,
              width: 40,
              height: 60,
              fit: BoxFit.cover,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    entry.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.theme.typography.body.sm.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _Status(
                    task: entry.lead,
                    rate: data.rates[entry.lead.taskId],
                    lead: downloadUnitLabel(entry.category, entry.tasks.length),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _PrimaryButton(
              state: entry.state,
              label: entry.title,
              onPress: () => actions.primary(entry.state, entry.tasks),
            ),
            const SizedBox(width: 8),
            Icon(
              FLucideIcons.chevronRight,
              size: 16,
              color: colors.mutedForeground,
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

/// Right-click on a row and the detail's more button.
List<FItemGroupMixin> _queueMenu(
  BuildContext context, {
  required QueueEntry entry,
  required QueueRowData data,
  required QueueActions actions,
  required bool canRaise,
  required VoidCallback close,
}) {
  final destructive = context.theme.colors.destructive;
  FItem item(
    IconData icon,
    String label,
    VoidCallback action, {
    Color? color,
  }) => FItem(
    prefix: Icon(icon, color: color),
    title: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: color == null ? null : TextStyle(color: color),
    ),
    onPress: () {
      close();
      action();
    },
  );
  final failed = entry.count(QueueState.failed);
  final waits =
      entry.state == QueueState.waiting || entry.state == QueueState.paused;
  return [
    FItemGroup(
      children: [
        if (failed == 0 || entry.state != QueueState.failed)
          item(
            entry.state == QueueState.paused
                ? FLucideIcons.play
                : FLucideIcons.pause,
            entry.state == QueueState.paused
                ? 'common.resume'.i18n
                : 'common.pause'.i18n,
            () => actions.primary(entry.state, entry.tasks),
          ),
        if (failed > 0)
          item(
            FLucideIcons.rotateCw,
            'download.retry_failed'.i18n.fill({'count': '$failed'}),
            () => actions.primary(QueueState.failed, entry.tasks),
          ),
        // never a silent swap: a full house names who gives way
        if (waits && data.running.length < data.slots)
          item(
            FLucideIcons.zap,
            'download.start_now'.i18n,
            () => actions.start(entry),
          )
        else if (waits)
          for (final other in data.running)
            item(
              FLucideIcons.zap,
              'download.start_instead'.i18n.fill({'title': other.title}),
              () => actions.start(entry, instead: other),
            ),
        if (canRaise)
          item(
            FLucideIcons.arrowUpToLine,
            'download.move_to_top_short'.i18n,
            () => actions.moveToTop(entry.tasks),
          ),
        item(
          FLucideIcons.info,
          'download.open_title'.i18n,
          () => data.onOpenTitle(entry),
        ),
      ],
    ),
    FItemGroup(
      children: [
        item(
          FLucideIcons.trash2,
          'download.remove_short'.i18n,
          () => actions.remove(entry.title, entry.tasks),
          color: destructive,
        ),
      ],
    ),
  ];
}

/// The picked title: what it is, what to do with it, its episodes.
class _QueueDetail extends StatelessWidget {
  const _QueueDetail({
    super.key,
    required this.entry,
    required this.canRaise,
    required this.data,
    required this.actions,
    required this.wide,
    required this.onClose,
  });

  final QueueEntry entry;
  final bool canRaise;
  final QueueRowData data;
  final QueueActions actions;
  final bool wide;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    final units = downloadUnitLabel(entry.category, entry.tasks.length);
    final (icon, name) = _primaryOf(entry.state);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.only(top: 8, bottom: 16),
          sliver: SliverToBoxAdapter(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!wide) ...[
                  PanelCloseButton(wide: wide, onPress: onClose),
                  const SizedBox(width: 8),
                ],
                DownloadCover(
                  url: data.covers[entry.id] ?? '',
                  title: entry.title,
                  width: 96,
                  height: 144,
                  borderRadius: 8,
                  fit: BoxFit.cover,
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: body.xl.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${sourceName(entry.package, data.sources)} · $units',
                        style: body.xs.copyWith(
                          color: context.theme.colors.mutedForeground,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FButton(
                            size: .sm,
                            mainAxisSize: .min,
                            prefix: Icon(icon),
                            onPress: () =>
                                actions.primary(entry.state, entry.tasks),
                            child: Text(name),
                          ),
                          FButton(
                            size: .sm,
                            variant: .outline,
                            mainAxisSize: .min,
                            prefix: const Icon(FLucideIcons.info),
                            onPress: () => data.onOpenTitle(entry),
                            child: Text('download.open_title'.i18n),
                          ),
                          FPopoverMenu(
                            menuAnchor: .topLeft,
                            childAnchor: .bottomLeft,
                            menuBuilder: (_, controller, _) => _queueMenu(
                              context,
                              entry: entry,
                              data: data,
                              actions: actions,
                              canRaise: canRaise,
                              close: controller.hide,
                            ),
                            builder: (_, controller, _) => FButton.icon(
                              variant: .outline,
                              size: .sm,
                              semanticsLabel: 'download.more_actions_for'.i18n
                                  .fill({'title': entry.title}),
                              onPress: controller.toggle,
                              child: const Icon(FLucideIcons.ellipsis),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (wide) ...[
                  const SizedBox(width: 8),
                  PanelCloseButton(wide: wide, onPress: onClose),
                ],
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Container(
            height: 40,
            padding: const EdgeInsets.only(left: 8),
            alignment: Alignment.centerLeft,
            child: Text(
              units,
              style: body.sm.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: FDivider(
            style: .delta(padding: .value(.symmetric(vertical: 4))),
          ),
        ),
        SliverList.builder(
          itemCount: entry.tasks.length,
          itemBuilder: (context, i) => _EpisodeRow(
            key: ValueKey(entry.tasks[i].taskId),
            task: entry.tasks[i],
            rate: data.rates[entry.tasks[i].taskId],
            actions: actions,
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}

/// Name, state right under it, its own controls.
class _EpisodeRow extends StatelessWidget {
  const _EpisodeRow({
    super.key,
    required this.task,
    required this.rate,
    required this.actions,
  });

  final proto.DownloadProgress task;
  final DownloadRate? rate;
  final QueueActions actions;

  @override
  Widget build(BuildContext context) {
    final name = episodeOf(task);
    final state = queueStateOf(task.status);
    Widget tool(
      IconData icon,
      String tip,
      String label,
      VoidCallback onPress,
    ) => FTooltip(
      tipBuilder: (_, _) => Text(tip),
      child: FButton.icon(
        variant: .ghost,
        size: .sm,
        semanticsLabel: label,
        onPress: onPress,
        child: Icon(icon),
      ),
    );
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.theme.typography.body.sm,
                ),
                const SizedBox(height: 2),
                _Status(task: task, rate: rate),
              ],
            ),
          ),
          const SizedBox(width: 16),
          if (state == QueueState.waiting)
            tool(
              FLucideIcons.arrowUpToLine,
              'download.move_to_top_short'.i18n,
              'download.move_to_top'.i18n.fill({'title': name}),
              () => actions.moveToTop([task]),
            ),
          _PrimaryButton(
            state: state,
            label: name,
            onPress: () => actions.primary(state, [task]),
          ),
          tool(
            FLucideIcons.x,
            'download.remove_short'.i18n,
            'download.remove_from_queue'.i18n.fill({'title': name}),
            () => actions.remove(name, [task]),
          ),
        ],
      ),
    );
  }
}

/// State in words, the numbers, one bar.
class _Status extends StatelessWidget {
  const _Status({required this.task, this.rate, this.lead = ''});

  final proto.DownloadProgress task;
  final DownloadRate? rate;

  /// Said first, e.g. how many episodes.
  final String lead;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final style = context.theme.typography.body.xs.copyWith(
      color: colors.mutedForeground,
      height: 1.5,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final value = task.total > 0
        ? (task.progress / task.total).clamp(0.0, 1.0)
        : 0.0;
    final state = queueStateOf(task.status);
    final converting = task.status == proto.DownloadStatus.CONVERTING;
    final amount = task.total > 0
        ? formatDownloadProgress(task.progress, task.total, task.mediaType)
        : '';
    final words = switch (state) {
      QueueState.failed =>
        task.error.isEmpty ? 'download.status.failed'.i18n : task.error,
      _ when converting => 'download.status.converting'.i18n,
      QueueState.downloading => amount,
      QueueState.waiting => 'download.status_waiting'.i18n,
      QueueState.paused => [
        'download.status.paused'.i18n,
        if (value > 0) amount,
      ].join(' · '),
    };
    final speed = switch (rate) {
      final r? when r.isKnown && state == QueueState.downloading => [
        formatDownloadRate(r.bytesPerSecond),
        formatDownloadEta(r.secondsRemaining ?? 0),
      ].where((s) => s.isNotEmpty).join(' · '),
      _ => '',
    };
    final text = [lead, words].where((s) => s.isNotEmpty).join(' · ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            if (state == QueueState.failed) ...[
              Icon(
                FLucideIcons.circleAlert,
                size: 14,
                color: colors.destructive,
              ),
              const SizedBox(width: 6),
            ],
            Expanded(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: state == QueueState.failed
                    ? style.copyWith(color: colors.destructive)
                    : style,
              ),
            ),
            if (speed.isNotEmpty) ...[
              const SizedBox(width: 12),
              Text(speed, style: style.copyWith(color: colors.foreground)),
            ],
          ],
        ),
        // a bar only where something has arrived
        if ((state == QueueState.downloading && !converting) ||
            (state == QueueState.paused && value > 0)) ...[
          const SizedBox(height: 6),
          Opacity(
            opacity: state == QueueState.paused ? 0.5 : 1,
            child: FDeterminateProgress(
              value: value,
              style: const .delta(
                constraints: BoxConstraints.tightFor(height: 4),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

(IconData, String) _primaryOf(QueueState state) => switch (state) {
  QueueState.downloading ||
  QueueState.waiting => (FLucideIcons.pause, 'common.pause'.i18n),
  QueueState.paused => (FLucideIcons.play, 'common.resume'.i18n),
  QueueState.failed => (FLucideIcons.rotateCw, 'common.retry'.i18n),
};

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.state,
    required this.label,
    required this.onPress,
  });

  final QueueState state;
  final String label;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final (icon, name) = _primaryOf(state);
    return FTooltip(
      tipBuilder: (_, _) => Text(name),
      child: FButton.icon(
        variant: .ghost,
        size: .sm,
        semanticsLabel: '$name $label',
        onPress: onPress,
        child: Icon(icon),
      ),
    );
  }
}
