import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode_download_control.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detail_page_provider.dart';
import 'package:miru_alpha/provider/detial_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/desktop_detail_hero.dart';
import 'package:miru_alpha/ui/features/detail/widget/detail_resume.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// Desktop episode / chapter section: header (title, count, group select)
/// + uniform tile grid. Up-next tile filled, watched tiles muted + check.
class DesktopDetailEpisodes extends HookConsumerWidget {
  const DesktopDetailEpisodes({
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

  /// Initial tile cap; long lists expand via "Show all".
  static const _initialCap = 48;
  static const _initialListCap = 24;

  /// Up to this many groups render as buttons; more use the select.
  static const _maxGroupButtons = 6;
  static const _minTileWidth = 168.0;
  static const _tileHeight = 44.0;
  static const _gap = 8.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final resume = DetailResume(
      detail: detail,
      meta: meta,
      detailUrl: detailUrl,
      detailPr: detailPr,
    )..watchDeps(ref);
    final groups = detail.episodes ?? const <ExtensionEpisodeGroup>[];
    final group = resume.groupIndex(ref);
    final showAll = useState(false);
    final asList = useState(
      MiruSettings.getSetting<String>(SettingKey.detailEpisodeLayout) == 'list',
    );
    void setLayout(bool list) {
      if (asList.value == list) return;
      asList.value = list;
      MiruSettings.setSettingSync(
        SettingKey.detailEpisodeLayout,
        list ? 'list' : 'grid',
      );
    }

    useEffect(() {
      showAll.value = false;
      return null;
    }, [group]);
    final history = ref.watch(detailPr.select((v) => v.historyList));
    final items = groups.isEmpty
        ? const <ExtensionEpisode>[]
        : groups[group].urls;
    final target = resume.targetIndex(ref);
    final colors = context.theme.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 36,
          child: Row(
            children: [
              Text(
                meta.type == ExtensionType.bangumi
                    ? 'media.episodes'.i18n
                    : 'detail.chapters'.i18n,
                style: context.theme.typography.body.lg.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colors.foreground,
                ),
              ),
              const SizedBox(width: DesktopDetailSpacing.tight),
              if (items.isNotEmpty &&
                  (groups.length < 2 || groups.length > _maxGroupButtons))
                Text(
                  '${items.length}',
                  style: context.theme.typography.body.sm.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
              const Spacer(),
              if (items.isNotEmpty) ...[
                _LayoutToggle(asList: asList.value, onChange: setLayout),
                const SizedBox(width: DesktopDetailSpacing.tight),
              ],
              if (groups.length > _maxGroupButtons)
                SizedBox(
                  width: 220,
                  child: FSelect<int>(
                    size: .sm,
                    control: .lifted(
                      value: group,
                      onChange: (v) {
                        if (v == null) return;
                        ref
                            .read(detailPageProviderProvider.notifier)
                            .setEpGroup(v);
                      },
                    ),
                    items: {
                      for (final (i, g) in groups.indexed)
                        groups.where((o) => o.title == g.title).length > 1
                                ? '${g.title} (${i + 1})'
                                : g.title:
                            i,
                    },
                  ),
                )
              else if (groups.length == 1 && groups.first.title.isNotEmpty)
                Text(
                  groups.first.title,
                  style: context.theme.typography.body.sm.copyWith(
                    color: colors.mutedForeground,
                  ),
                ),
            ],
          ),
        ),
        if (groups.length > 1 && groups.length <= _maxGroupButtons) ...[
          const SizedBox(height: DesktopDetailSpacing.tight),
          _GroupButtons(
            groups: groups,
            selected: group,
            onSelect: (v) =>
                ref.read(detailPageProviderProvider.notifier).setEpGroup(v),
          ),
        ],
        const SizedBox(height: DesktopDetailSpacing.block),
        if (items.isEmpty)
          _Empty(text: 'detail.no_chapters'.i18n)
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final cols = asList.value
                  ? 1
                  : math.max(
                      1,
                      ((constraints.maxWidth + _gap) / (_minTileWidth + _gap))
                          .floor(),
                    );
              final tileW = (constraints.maxWidth - (cols - 1) * _gap) / cols;
              // Cap rounded to whole rows; always includes the up-next tile.
              final need = math.max(
                asList.value ? _initialListCap : _initialCap,
                (target ?? 0) + 1,
              );
              final cap = ((need + cols - 1) ~/ cols) * cols;
              final visible = showAll.value
                  ? items.length
                  : math.min(cap, items.length);
              History? historyOf(int i) =>
                  history.firstWhereOrNull((h) => h.url == items[i].url);
              void open(int i) =>
                  resume.open(context, ref, group: group, index: i);
              EpisodeDownloadTarget targetOf(int i) => EpisodeDownloadTarget(
                meta: meta,
                detailTitle: detail.title,
                groupTitle: groups.elementAtOrNull(group)?.title,
                detailUrl: detailUrl,
                episode: items[i],
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: asList.value
                        ? FTileGroup(
                            key: const ValueKey('list'),
                            style: episodeTileGroupStyle,
                            children: [
                              for (var i = 0; i < visible; i++)
                                _episodeRow(
                                  context,
                                  index: i,
                                  item: items[i],
                                  history: historyOf(i),
                                  upNext: i == target,
                                  download: targetOf(i),
                                  onPress: () => open(i),
                                ),
                            ],
                          )
                        : Wrap(
                            key: const ValueKey('grid'),
                            spacing: _gap,
                            runSpacing: _gap,
                            children: [
                              for (var i = 0; i < visible; i++)
                                SizedBox(
                                  width: tileW,
                                  height: _tileHeight,
                                  child: _EpisodeTile(
                                    item: items[i],
                                    history: historyOf(i),
                                    upNext: i == target,
                                    download: targetOf(i),
                                    onPress: () => open(i),
                                  ),
                                ),
                            ],
                          ),
                  ),
                  if (items.length > cap)
                    Padding(
                      padding: const EdgeInsets.only(
                        top: DesktopDetailSpacing.block,
                      ),
                      child: Center(
                        child: FButton(
                          variant: .outline,
                          size: .sm,
                          mainAxisSize: .min,
                          onPress: () => showAll.value = !showAll.value,
                          suffix: Icon(
                            showAll.value
                                ? FLucideIcons.chevronUp
                                : FLucideIcons.chevronDown,
                          ),
                          child: Text(
                            showAll.value
                                ? 'media.show_less'.i18n
                                : 'detail.show_all'.fill({
                                    'count': '${items.length}',
                                  }),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
      ],
    );
  }
}

/// Watch fraction 0..1 from a history entry.
double _progressOf(History? h) => h == null || h.totalProgress <= 0
    ? 0.0
    : (h.progress / h.totalProgress).clamp(0.0, 1.0);

extension on DesktopDetailEpisodes {
  /// List row: number | name + status phrase | state glyph. Up next selected.
  FTile _episodeRow(
    BuildContext context, {
    required int index,
    required ExtensionEpisode item,
    required History? history,
    required bool upNext,
    required EpisodeDownloadTarget download,
    required VoidCallback onPress,
  }) {
    final colors = context.theme.colors;
    final progress = _progressOf(history);
    final watched = progress >= 0.95;
    final inProgress = progress > 0 && !watched;
    final h = history;
    String? remaining;
    if (inProgress && h != null) {
      final left = h.totalProgress - h.progress;
      remaining = meta.type == ExtensionType.bangumi
          ? 'media.remaining_time'.fill({'minutes': '${(left / 60).ceil()}'})
          : 'detail.remaining_pages'.fill({'pages': '$left'});
    }
    final status = [
      if (upNext) 'detail.up_next'.i18n,
      if (watched) 'detail.watched'.i18n,
      ?remaining,
    ].join('  ·  ');
    final muted = watched && !upNext;
    return FTile(
      selected: upNext,
      onPress: onPress,
      prefix: SizedBox(
        width: 28,
        child: Text(
          '${index + 1}',
          textAlign: TextAlign.end,
          style: context.theme.typography.body.sm.copyWith(
            color: colors.mutedForeground,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
      title: Text(
        item.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: muted ? colors.mutedForeground : null,
          fontWeight: upNext ? FontWeight.w600 : null,
        ),
      ),
      // read status, then download status; equal row heights across states
      details: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: DesktopDetailSpacing.tight,
        children: [
          if (inProgress)
            SizedBox(
              width: 80,
              height: 4,
              child: FDeterminateProgress(value: progress),
            ),
          if (status.isNotEmpty) Text(status),
          _DownloadStatusText(target: download, lead: status.isNotEmpty),
        ],
      ),
      suffix: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // "Watched" is already in details; play marks the next episode
          if (upNext) const Icon(FLucideIcons.play),
          EpisodeDownloadButton(target: download, extent: 32, glyph: 16),
        ],
      ),
    );
  }
}

/// Episode groups as buttons (selected filled) with per-group counts.
class _GroupButtons extends StatelessWidget {
  const _GroupButtons({
    required this.groups,
    required this.selected,
    required this.onSelect,
  });
  final List<ExtensionEpisodeGroup> groups;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: DesktopDetailSpacing.tight,
      runSpacing: DesktopDetailSpacing.tight,
      children: [
        for (final (i, g) in groups.indexed)
          FButton(
            size: .sm,
            mainAxisSize: .min,
            variant: i == selected ? .secondary : .outline,
            onPress: () => onSelect(i),
            suffix: Text(
              '${g.urls.length}',
              style: context.theme.typography.body.xs.copyWith(
                color: context.theme.colors.mutedForeground,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            child: Text(
              g.title.isEmpty ? '${i + 1}' : g.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }
}

/// Grid / list switch: the active one filled, the other ghost.
class _LayoutToggle extends StatelessWidget {
  const _LayoutToggle({required this.asList, required this.onChange});
  final bool asList;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    Widget option(bool list, IconData icon, String tip) => FTooltip(
      tipBuilder: (_, _) => Text(tip),
      child: FButton.icon(
        size: .sm,
        variant: asList == list ? .secondary : .ghost,
        onPress: () => onChange(list),
        child: Icon(icon),
      ),
    );
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        option(false, FLucideIcons.layoutGrid, 'detail.view_grid'.i18n),
        option(true, FLucideIcons.list, 'detail.view_list'.i18n),
      ],
    );
  }
}

/// One episode: name, state glyphs (check = watched, download state) and a
/// 2px progress line while partially watched. Geometry fixed across states.
class _EpisodeTile extends ConsumerWidget {
  const _EpisodeTile({
    required this.item,
    required this.history,
    required this.upNext,
    required this.download,
    required this.onPress,
  });

  final ExtensionEpisode item;
  final History? history;
  final bool upNext;
  final EpisodeDownloadTarget download;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final h = history;
    final progress = _progressOf(h);
    final watched = progress >= 0.95;
    final inProgress = progress > 0 && !watched;
    final fg = upNext
        ? colors.secondaryForeground
        : watched
        ? colors.mutedForeground
        : colors.foreground;

    final dl = ref.watch(episodeDownloadProvider(download.ref));
    final dlLabel = episodeDownloadLabel(dl);
    // right-click / long-press: play + every download action
    return FContextMenu(
      menuBuilder: (context, controller, _) => episodeDownloadMenu(
        context,
        ref,
        target: download,
        d: dl,
        close: controller.hide,
        onOpen: onPress,
      ),
      child: FTooltip(
        tipBuilder: (_, _) =>
            Text(dlLabel == null ? item.name : '${item.name}\n$dlLabel'),
        child: FButton.raw(
          variant: upNext ? .secondary : .outline,
          onPress: onPress,
          child: SizedBox.expand(
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.theme.typography.body.sm.copyWith(
                            color: fg,
                            fontWeight: upNext ? FontWeight.w600 : null,
                          ),
                        ),
                      ),
                      if (upNext || watched) ...[
                        const SizedBox(width: DesktopDetailSpacing.tight),
                        Icon(
                          upNext ? FLucideIcons.play : FLucideIcons.check,
                          size: 14,
                          color: fg,
                        ),
                      ],
                      if (dl.phase != EpisodeDownloadPhase.none) ...[
                        const SizedBox(width: DesktopDetailSpacing.tight),
                        EpisodeDownloadGlyph(d: dl, size: 14),
                      ],
                    ],
                  ),
                ),
                if (inProgress)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: SizedBox(
                      height: 2,
                      child: FDeterminateProgress(value: progress),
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

class _Empty extends StatelessWidget {
  const _Empty({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    return Container(
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(FLucideIcons.listX, size: 16, color: colors.mutedForeground),
          const SizedBox(width: DesktopDetailSpacing.tight),
          Text(
            text,
            style: context.theme.typography.body.sm.copyWith(
              color: colors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}

/// Download phrase in a row's details (live: rebuilds on progress only).
class _DownloadStatusText extends ConsumerWidget {
  const _DownloadStatusText({required this.target, required this.lead});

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
