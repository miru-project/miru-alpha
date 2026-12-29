import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/ui/core/dialog/dialog.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_downloads_model.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_downloads_split.dart';
import 'package:miru_alpha/ui/features/download/downloads_adapters.dart';
import 'package:miru_alpha/ui/features/download/downloads_models.dart';
import 'package:miru_alpha/ui/features/download/widget/download_tiles.dart';
import 'package:miru_alpha/ui/features/download/widget/downloads_chrome.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/download/size_format.dart';
import 'package:path/path.dart' as p;

/// Shows the folder a finished download lies in.
Future<void> openDownloadFolder(String savePath) async {
  if (savePath.isNotEmpty && await openDownloadFile(p.dirname(savePath))) {
    return;
  }
  showSimpleToast('download.open_folder_failed'.i18n);
}

/// What is on disk; a press opens the title's episodes.
class DesktopSavedView extends HookConsumerWidget {
  const DesktopSavedView({
    super.key,
    required this.titles,
    required this.sizes,
    required this.queued,
    required this.onShowQueue,
    this.initial,
  });

  final List<SavedTitle> titles;
  final DownloadSizeIndex sizes;

  /// Entry id to episodes still in the queue.
  final Map<String, int> queued;
  final ValueChanged<String> onShowQueue;

  /// Entry id opened first.
  final String? initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = useState(initial);
    final chosen = titles.where((t) => t.id == picked.value).firstOrNull;
    return DownloadsSplit(
      picked: chosen != null,
      list: ListView.builder(
        padding: const EdgeInsets.only(bottom: 32),
        itemCount: titles.length,
        itemBuilder: (context, i) {
          final t = titles[i];
          return _TitleRow(
            key: ValueKey(t.id),
            title: t,
            cover: sizes.covers[t.id] ?? '',
            selected: t.id == chosen?.id,
            onPress: () => picked.value = t.id == chosen?.id ? null : t.id,
          );
        },
      ),
      detail: (context, wide) => _TitleDetail(
        // selection belongs to one title
        key: ValueKey(chosen!.id),
        title: chosen,
        sizes: sizes,
        queued: queued[chosen.id] ?? 0,
        onShowQueue: () => onShowQueue(chosen.id),
        wide: wide,
        onClose: () => picked.value = null,
      ),
    );
  }
}

class _TitleRow extends StatelessWidget {
  const _TitleRow({
    super.key,
    required this.title,
    required this.cover,
    required this.selected,
    required this.onPress,
  });

  final SavedTitle title;
  final String cover;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final body = context.theme.typography.body;
    return FItem.raw(
      selected: selected,
      style: const .delta(
        padding: .value(EdgeInsets.zero),
        rawContentStyle: .delta(
          padding: .value(.all(8)),
          prefixIconSpacing: 12,
        ),
      ),
      onPress: onPress,
      prefix: DownloadCover(
        url: cover,
        title: title.title,
        width: 40,
        height: 60,
        fit: BoxFit.cover,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: body.sm.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    downloadUnitLabel(title.category, title.rows.length),
                    if (title.bytes > 0) formatBytes(title.bytes),
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: body.xs.copyWith(
                    color: context.theme.colors.mutedForeground,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            FLucideIcons.chevronRight,
            size: 16,
            color: context.theme.colors.mutedForeground,
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

class _TitleDetail extends HookConsumerWidget {
  const _TitleDetail({
    super.key,
    required this.title,
    required this.sizes,
    required this.queued,
    required this.onShowQueue,
    required this.wide,
    required this.onClose,
  });

  final SavedTitle title;
  final DownloadSizeIndex sizes;
  final int queued;
  final VoidCallback onShowQueue;
  final bool wide;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final body = context.theme.typography.body;
    final muted = body.xs.copyWith(color: colors.mutedForeground, height: 1.5);
    final next = nextToPlay(
      title,
      ref.watch(historyPageProvider.select((s) => s.history)),
    );
    // null = not selecting
    final selection = useState<Set<int>?>(null);
    final anchor = useRef<int?>(null);
    final selected = selection.value;
    final cover = sizes.covers[title.id] ?? '';

    void play(proto.Download row) =>
        openDownloadWatchSession(context, ref, row, cover: cover);

    void toggle(int i) {
      final id = title.rows[i].id;
      final from = anchor.value;
      final next = {...?selection.value};
      final add = !next.contains(id);
      if (HardwareKeyboard.instance.isShiftPressed && from != null) {
        for (var k = math.min(from, i); k <= math.max(from, i); k++) {
          next.add(title.rows[k].id);
        }
      } else {
        add ? next.add(id) : next.remove(id);
      }
      anchor.value = i;
      selection.value = next;
    }

    Future<void> delete(List<proto.Download> rows) async {
      final done = await _confirmDelete(context, ref, title, rows, sizes);
      if (done && context.mounted) selection.value = null;
    }

    final chosen = [
      for (final d in title.rows)
        if (selected?.contains(d.id) ?? false) d,
    ];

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
                  url: cover,
                  title: title.title,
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
                        title.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: body.xl.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        [
                          sourceName(title.package, sizes.extensionNames),
                          downloadUnitLabel(title.category, title.rows.length),
                          if (title.bytes > 0) formatBytes(title.bytes),
                        ].join(' · '),
                        style: muted,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FButton(
                            size: .sm,
                            mainAxisSize: .min,
                            prefix: const Icon(FLucideIcons.play),
                            onPress: () => play(next.row),
                            child: Flexible(
                              child: Text(
                                (next.resumes
                                        ? 'download.resume_ep'
                                        : 'download.play_episode')
                                    .i18n
                                    .fill({'ep': episodeOfRow(next.row)}),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                          FButton(
                            size: .sm,
                            variant: .outline,
                            mainAxisSize: .min,
                            prefix: const Icon(FLucideIcons.info),
                            onPress: () => openDownloadDetail(
                              context,
                              ref,
                              title.rows.first,
                            ),
                            child: Text('download.open_title'.i18n),
                          ),
                          FButton(
                            size: .sm,
                            variant: .outline,
                            mainAxisSize: .min,
                            prefix: const Icon(FLucideIcons.folderOpen),
                            onPress: () =>
                                openDownloadFolder(next.row.savePath),
                            child: Text('download.show_in_folder'.i18n),
                          ),
                          if (queued > 0)
                            FButton(
                              size: .sm,
                              variant: .ghost,
                              mainAxisSize: .min,
                              suffix: const Icon(FLucideIcons.arrowRight),
                              onPress: onShowQueue,
                              child: Text(
                                'download.still_in_queue'.i18n.fill({
                                  'count': '$queued',
                                }),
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
          child: SizedBox(
            height: 40,
            child: Row(
              children: [
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    selected == null
                        ? downloadUnitLabel(title.category, title.rows.length)
                        : 'download.selected_count'.i18n.fill({
                            'count': '${chosen.length}',
                          }),
                    style: body.sm.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (selected != null) ...[
                  FButton(
                    size: .xs,
                    variant: .ghost,
                    mainAxisSize: .min,
                    onPress: () =>
                        selection.value = {for (final d in title.rows) d.id},
                    child: Text('common.select_all'.i18n),
                  ),
                  const SizedBox(width: 8),
                  FButton(
                    size: .xs,
                    variant: .destructive,
                    mainAxisSize: .min,
                    prefix: const Icon(FLucideIcons.trash2),
                    onPress: chosen.isEmpty ? null : () => delete(chosen),
                    child: Text(_deleteLabel(chosen, sizes)),
                  ),
                  const SizedBox(width: 8),
                ],
                FButton(
                  size: .xs,
                  variant: .outline,
                  mainAxisSize: .min,
                  onPress: () {
                    anchor.value = null;
                    selection.value = selected == null ? {} : null;
                  },
                  child: Text(
                    (selected == null ? 'common.select' : 'common.done').i18n,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SliverToBoxAdapter(
          child: FDivider(
            style: .delta(padding: .value(.symmetric(vertical: 4))),
          ),
        ),
        SliverFixedExtentList.builder(
          itemExtent: 44,
          itemCount: title.rows.length,
          itemBuilder: (context, i) {
            final d = title.rows[i];
            return _EpisodeRow(
              key: ValueKey(d.id),
              name: episodeOfRow(d),
              size: sizes.byRow['${d.id}'] ?? 0,
              next: d.id == next.row.id,
              selected: selected?.contains(d.id),
              onPress: () => selected == null ? play(d) : toggle(i),
              onFolder: () => openDownloadFolder(d.savePath),
              onDelete: () => delete([d]),
            );
          },
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 32)),
      ],
    );
  }
}

String _deleteLabel(List<proto.Download> rows, DownloadSizeIndex sizes) {
  final bytes = rows.fold<int>(0, (n, d) => n + (sizes.byRow['${d.id}'] ?? 0));
  return bytes > 0
      ? 'download.delete_count_size'.i18n.fill({
          'count': '${rows.length}',
          'size': formatBytes(bytes),
        })
      : 'download.remove_count'.i18n.fill({'count': '${rows.length}'});
}

/// Asks once, for one episode or many. True once they are gone.
Future<bool> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  SavedTitle title,
  List<proto.Download> rows,
  DownloadSizeIndex sizes,
) async {
  final notifier = ref.read(downloadProvider.notifier);
  final deleteFile = await showMiruDialog<bool>(
    context: context,
    title: Text(
      rows.length == 1
          ? 'download.delete_episode'.i18n.fill({
              'ep': episodeOfRow(rows.first),
            })
          : _deleteLabel(rows, sizes),
    ),
    body: Text('download.delete_body'.i18n.fill({'title': title.title})),
    actions: [
      Flexible(
        child: Wrap(
          alignment: .end,
          spacing: 8,
          runSpacing: 8,
          children: [
            Builder(
              builder: (context) => FButton(
                size: .sm,
                variant: .ghost,
                mainAxisSize: .min,
                onPress: () => Navigator.of(context).pop(),
                child: Text('common.cancel'.i18n),
              ),
            ),
            Builder(
              builder: (context) => FButton(
                size: .sm,
                variant: .outline,
                mainAxisSize: .min,
                onPress: () => Navigator.of(context).pop(false),
                child: Text('download.keep_files'.i18n),
              ),
            ),
            Builder(
              builder: (context) => FButton(
                size: .sm,
                variant: .destructive,
                mainAxisSize: .min,
                onPress: () => Navigator.of(context).pop(true),
                child: Text('download.delete_files'.i18n),
              ),
            ),
          ],
        ),
      ),
    ],
  );
  if (deleteFile == null) return false;
  await notifier.removeHistoryEntries(rows, deleteFiles: deleteFile);
  return true;
}

/// Press plays; folder and delete wait for the pointer (or the keyboard).
class _EpisodeRow extends HookWidget {
  const _EpisodeRow({
    super.key,
    required this.name,
    required this.size,
    required this.next,
    required this.selected,
    required this.onPress,
    required this.onFolder,
    required this.onDelete,
  });

  final String name;
  final int size;

  /// What the big button plays.
  final bool next;

  /// Null outside select mode.
  final bool? selected;
  final VoidCallback onPress;
  final VoidCallback onFolder;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final body = context.theme.typography.body;
    final hovered = useState(false);
    FItem item(IconData icon, String label, VoidCallback action, [Color? c]) =>
        FItem(
          prefix: Icon(icon, color: c),
          title: Text(label, style: c == null ? null : TextStyle(color: c)),
          onPress: action,
        );
    return MouseRegion(
      onEnter: (_) => hovered.value = true,
      onExit: (_) => hovered.value = false,
      child: FContextMenu(
        menuBuilder: (_, controller, _) {
          VoidCallback then(VoidCallback action) => () {
            controller.hide();
            action();
          };
          return [
            FItemGroup(
              children: [
                item(FLucideIcons.play, 'common.play'.i18n, then(onPress)),
                item(
                  FLucideIcons.folderOpen,
                  'download.show_in_folder'.i18n,
                  then(onFolder),
                ),
              ],
            ),
            FItemGroup(
              children: [
                item(
                  FLucideIcons.trash2,
                  'common.delete'.i18n,
                  then(onDelete),
                  colors.destructive,
                ),
              ],
            ),
          ];
        },
        child: FItem.raw(
          selected: selected ?? false,
          semanticsLabel: name,
          style: const .delta(
            padding: .value(EdgeInsets.zero),
            rawContentStyle: .delta(
              padding: .value(.symmetric(horizontal: 8)),
              prefixIconSpacing: 12,
            ),
          ),
          onPress: onPress,
          prefix: SizedBox.square(
            dimension: 20,
            child: switch (selected) {
              final on? => ExcludeFocus(
                child: IgnorePointer(child: FCheckbox(value: on)),
              ),
              null => Icon(
                FLucideIcons.play,
                size: 16,
                color: hovered.value || next
                    ? colors.foreground
                    : colors.mutedForeground,
              ),
            },
          ),
          child: SizedBox(
            height: 44,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: body.sm.copyWith(
                      fontWeight: next ? FontWeight.w600 : null,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  size > 0 ? formatBytes(size) : '',
                  style: body.xs.copyWith(
                    color: colors.mutedForeground,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 12),
                if (selected == null)
                  // stays in the tree: reachable by keyboard
                  Opacity(
                    opacity: hovered.value ? 1 : 0.45,
                    child: Row(
                      children: [
                        FTooltip(
                          tipBuilder: (_, _) =>
                              Text('download.show_in_folder'.i18n),
                          child: FButton.icon(
                            variant: .ghost,
                            size: .xs,
                            semanticsLabel: 'download.show_in_folder'.i18n,
                            onPress: onFolder,
                            child: const Icon(FLucideIcons.folderOpen),
                          ),
                        ),
                        FTooltip(
                          tipBuilder: (_, _) => Text('common.delete'.i18n),
                          child: FButton.icon(
                            variant: .ghost,
                            size: .xs,
                            semanticsLabel: 'download.delete_episode'.i18n.fill(
                              {'ep': name},
                            ),
                            onPress: onDelete,
                            child: const Icon(FLucideIcons.trash2),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
