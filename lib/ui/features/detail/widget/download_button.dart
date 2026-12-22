import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:miru_alpha/ui/features/detail/widget/desktop_detail_episodes.dart';
import 'package:miru_alpha/ui/features/detail/widget/desktop_detail_hero.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/detail_page_provider.dart';
import 'package:miru_alpha/provider/download/download_sheet_provider.dart';
import 'package:miru_alpha/provider/download/episode_batch_provider.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode_download_control.dart';
import 'package:miru_alpha/utils/core/episode_label.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

class DownloadButton extends StatelessWidget {
  const DownloadButton({
    super.key,
    required this.isIcon,
    required this.detail,
    required this.meta,
    this.varient,
    required this.detailUrl,
  });

  final bool isIcon;
  final Detail detail;
  final ExtensionMeta meta;
  final FButtonVariant? varient;
  final String detailUrl;

  @override
  Widget build(BuildContext context) {
    if (isIcon) {
      return FButton.icon(
        variant: varient ?? .secondary,
        onPress: () => onTap(context),
        child: Icon(FLucideIcons.download),
      );
    }
    return FButton(
      mainAxisSize: .min,
      variant: varient ?? .secondary,
      prefix: Icon(FLucideIcons.download),
      onPress: () => onTap(context),
      child: Text('download.name'.i18n),
    );
  }

  void onTap(BuildContext context) {
    showFDialog(
      context: context,
      builder: (context, _, animation) => _DownloadDialog(
        detail: detail,
        meta: meta,
        animation: animation,
        detailUrl: detailUrl,
      ),
    );
  }
}

/// Batch picker: pressing tiles selects them (Shift = range), the footer
/// queues the selection. A tile's own button still handles that one episode.
class _DownloadDialog extends HookConsumerWidget {
  const _DownloadDialog({
    required this.detail,
    required this.meta,
    required this.animation,
    required this.detailUrl,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final Animation<double> animation;
  final String detailUrl;

  /// Everything in the dialog but the list.
  static const _chrome = 380.0;
  static const _maxWidth = 720.0;
  static const _gap = DesktopDetailSpacing.tight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final groups = detail.episodes ?? const <ExtensionEpisodeGroup>[];
    // opens on the page's group
    final groupIndex = useState(
      ref.read(detailPageProviderProvider).epGroupIdx,
    );
    final index = groups.isEmpty
        ? 0
        : groupIndex.value.clamp(0, groups.length - 1);
    final items = groups.elementAtOrNull(index)?.urls ?? const [];

    final DetailRef detailRef = (
      package: meta.packageName,
      detailUrl: detailUrl,
    );
    final batchPr = episodeBatchProvider(detailRef);
    final batch = ref.watch(batchPr);
    final busy = ref.watch(busyEpisodeKeysProvider(detailRef));

    // picks survive a group switch
    final picked = useState(const <String>{});
    final anchor = useRef<int?>(null);
    final quality = useState(
      MiruSettings.getSetting<String>(SettingKey.downloadQuality) ?? '',
    );
    final selected = picked.value.where((k) => !busy.contains(k)).toSet();

    // failed ones come back selected: one press retries them
    ref.listen(batchPr, (prev, next) {
      if (prev?.running == true && !next.running && next.failed.isNotEmpty) {
        picked.value = {...picked.value, ...next.failed};
      }
    });

    EpisodeDownloadTarget targetOf(int group, int i) => EpisodeDownloadTarget(
      meta: meta,
      detailTitle: detail.title,
      groupTitle: groups[group].title,
      detailUrl: detailUrl,
      episode: groups[group].urls[i],
    );

    void showGroup(int v) {
      groupIndex.value = v;
      anchor.value = null;
    }

    void press(int i) {
      final from = anchor.value;
      final add = !selected.contains(targetOf(index, i).key);
      final range = HardwareKeyboard.instance.isShiftPressed && from != null;
      final keys = {
        for (
          var n = range ? math.min(from, i) : i;
          n <= (range ? math.max(from, i) : i);
          n++
        )
          targetOf(index, n).key,
      }..removeWhere(busy.contains);
      picked.value = range || add
          ? {...selected, ...keys}
          : selected.difference(keys);
      anchor.value = i;
    }

    // story order inside each group: a series downloads one at a time
    // one task per key: same-named episodes share it
    List<DownloadTarget> targets() => {
      for (final (g, group) in groups.indexed)
        for (final t in [
          for (var i = 0; i < group.urls.length; i++) targetOf(g, i),
        ].inStoryOrder)
          if (selected.contains(t.key)) t.key: t.download,
    }.values.toList();

    Future<void> download() async {
      final before = picked.value;
      final queue = targets();
      picked.value = const {};
      anchor.value = null;
      final ok = await ref
          .read(batchPr.notifier)
          .add(queue, quality: quality.value);
      // held by the network policy: keep the picks
      if (!ok && context.mounted) picked.value = before;
    }

    final open = {for (var i = 0; i < items.length; i++) targetOf(index, i).key}
      ..removeWhere(busy.contains);
    final allPicked = open.isNotEmpty && open.every(selected.contains);
    final muted = context.theme.typography.body.sm.copyWith(
      color: context.theme.colors.mutedForeground,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    // dialog margins + padding: 112
    final media = MediaQuery.of(context);
    final width = math.min(_maxWidth, media.size.width - 80) - 32;
    final columns = width >= 560 ? 2 : 1;
    final extent = media.textScaler.scale(20) + 24;
    final rows = (items.length / columns).ceil();
    final gridHeight = math.min(
      rows * (extent + _gap) - _gap,
      (media.size.height - _chrome).clamp(96.0, 460.0),
    );

    return MiruDialog(
      animation: animation,
      semanticsLabel: 'download.name'.i18n,
      constraints: const BoxConstraints(minWidth: 280, maxWidth: _maxWidth),
      body: SizedBox(
        width: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(detail: detail, meta: meta, detailRef: detailRef),
            const SizedBox(height: DesktopDetailSpacing.block),
            if (groups.length > 1) ...[
              if (groups.length <= DesktopDetailEpisodes.maxGroupButtons)
                EpisodeGroupButtons(
                  groups: groups,
                  selected: index,
                  onSelect: showGroup,
                )
              else
                FSelect<int>(
                  control: .lifted(
                    value: index,
                    onChange: (v) {
                      if (v != null) showGroup(v);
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
              const SizedBox(height: DesktopDetailSpacing.block),
            ],
            if (items.isEmpty)
              Text('detail.no_chapters'.i18n)
            else ...[
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: Text(
                      selected.isEmpty
                          ? 'detail.batch_hint'.i18n
                          : 'download.selected_count'.i18n.fill({
                              'count': '${selected.length}',
                            }),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: selected.isEmpty
                          ? muted
                          : muted.copyWith(
                              color: context.theme.colors.foreground,
                              fontWeight: FontWeight.w600,
                            ),
                    ),
                  ),
                  if (selected.isNotEmpty)
                    FButton(
                      variant: .ghost,
                      size: .sm,
                      mainAxisSize: .min,
                      onPress: () => picked.value = const {},
                      child: Text('detail.batch_clear'.i18n),
                    ),
                  FButton(
                    variant: .outline,
                    size: .sm,
                    mainAxisSize: .min,
                    onPress: open.isEmpty || allPicked
                        ? null
                        : () => picked.value = {...selected, ...open},
                    child: Text('common.select_all'.i18n),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: gridHeight,
                child: GridView.builder(
                  key: ValueKey(index),
                  padding: EdgeInsets.zero,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisExtent: extent,
                    mainAxisSpacing: _gap,
                    crossAxisSpacing: _gap,
                  ),
                  itemCount: items.length,
                  itemBuilder: (_, i) {
                    final target = targetOf(index, i);
                    // FTile sizes itself, a tight cell breaks its layout
                    return Center(
                      child: _PickTile(
                        target: target,
                        idle: !busy.contains(target.key),
                        selected: selected.contains(target.key),
                        onPress: () => press(i),
                      ),
                    );
                  },
                ),
              ),
            ],
            if (batch.running) ...[
              const SizedBox(height: 8),
              Row(
                spacing: 8,
                children: [
                  const FCircularProgress(),
                  Expanded(
                    child: Text(
                      'detail.batch_adding'.i18n.fill({
                        'done': '${batch.current}',
                        'total': '${batch.total}',
                      }),
                      style: muted,
                    ),
                  ),
                  FButton(
                    variant: .ghost,
                    size: .sm,
                    mainAxisSize: .min,
                    onPress: ref.read(batchPr.notifier).stop,
                    child: Text('detail.batch_stop'.i18n),
                  ),
                ],
              ),
            ] else if (batch.failed.any(selected.contains)) ...[
              const SizedBox(height: 8),
              Text(
                'detail.batch_failed'.i18n.fill({
                  'count': '${batch.failed.where(selected.contains).length}',
                }),
                style: muted.copyWith(color: context.theme.colors.destructive),
              ),
            ],
          ],
        ),
      ),
      actions: [
        // pages have no quality
        if (meta.type == ExtensionType.bangumi && items.isNotEmpty) ...[
          SizedBox(
            width: 160,
            child: FSelect<String>(
              control: .lifted(
                value: quality.value,
                onChange: (v) {
                  if (v != null) quality.value = v;
                },
              ),
              items: {
                'detail.batch_quality_best'.i18n: '',
                // a remembered rung may be off the usual list
                for (final q in {
                  ...downloadQualityOptions,
                  if (quality.value.isNotEmpty) quality.value,
                })
                  'detail.batch_quality_max'.i18n.fill({'quality': q}): q,
              },
            ),
          ),
          const Spacer(),
        ],
        FButton(
          variant: .outline,
          mainAxisSize: .min,
          onPress: () => Navigator.of(context).pop(),
          child: Text('common.close'.i18n),
        ),
        FButton(
          mainAxisSize: .min,
          onPress: selected.isEmpty ? null : download,
          child: Text(
            selected.isEmpty
                ? 'detail.dl_download'.i18n
                : 'detail.batch_download'.i18n.fill({
                    'count': '${selected.length}',
                  }),
          ),
        ),
      ],
    );
  }
}

/// Cover, title, how much there is and how much is already saved.
class _Header extends ConsumerWidget {
  const _Header({
    required this.detail,
    required this.meta,
    required this.detailRef,
  });

  final Detail detail;
  final ExtensionMeta meta;
  final DetailRef detailRef;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = context.theme;
    final saved = ref.watch(detailDownloadsProvider(detailRef)).value ?? [];
    final total = [for (final g in detail.episodes ?? []) ...g.urls].length;
    final count = meta.type == ExtensionType.bangumi
        ? 'detail.episode_count'
        : 'detail.chapter_count';
    return Row(
      spacing: DesktopDetailSpacing.block,
      children: [
        ImageWidget(
          imageUrl: detail.cover ?? '',
          width: 48,
          height: 68,
          fit: BoxFit.cover,
          borderRadius: 6,
          errChild: const MiruCard(
            child: Center(child: Icon(FLucideIcons.image, size: 16)),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                detail.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.typography.body.lg.copyWith(
                  color: theme.colors.foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                [
                  count.i18n.fill({'count': '$total'}),
                  if (saved.isNotEmpty)
                    'detail.batch_saved'.i18n.fill({
                      'count': '${saved.length}',
                    }),
                ].join('  ·  '),
                style: theme.typography.body.sm.copyWith(
                  color: theme.colors.mutedForeground,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One selectable episode: box, name, download state, own action button.
class _PickTile extends StatelessWidget {
  const _PickTile({
    required this.target,
    required this.idle,
    required this.selected,
    required this.onPress,
  });

  final EpisodeDownloadTarget target;

  /// False once it has a download: nothing to select.
  final bool idle;
  final bool selected;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) {
    final colors = context.theme.colors;
    final style = context.theme.style;
    return FTile(
      selected: selected,
      // stock tiles have no selected look
      style: .delta(
        contentDecoration: selected
            ? .delta([
                .all(
                  .shapeDelta(
                    color: colors.secondary,
                    shape: RoundedSuperellipseBorder(
                      side: BorderSide(
                        color: colors.primary,
                        width: style.borderWidth,
                      ),
                      borderRadius: style.borderRadius.md,
                    ),
                  ),
                ),
              ])
            : null,
        contentStyle: .delta(
          suffixedPadding: const .value(
            EdgeInsetsDirectional.fromSTEB(12, 6, 6, 6),
          ),
        ),
      ),
      // the tile is the control; the box only shows it
      prefix: SizedBox.square(
        dimension: 16,
        child: idle
            ? ExcludeFocus(
                child: ExcludeSemantics(
                  child: IgnorePointer(child: FCheckbox(value: selected)),
                ),
              )
            : null,
      ),
      title: FTooltip(
        tipBuilder: (_, _) => Text(target.episode.name),
        child: Text(
          target.episode.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: idle ? null : TextStyle(color: colors.mutedForeground),
        ),
      ),
      details: EpisodeDownloadStatusText(target: target),
      suffix: EpisodeDownloadButton(
        target: target,
        extent: 32,
        glyph: 16,
        onLeave: () => Navigator.of(context).pop(),
      ),
      onPress: idle ? onPress : null,
    );
  }
}

extension on List<EpisodeDownloadTarget> {
  Iterable<EpisodeDownloadTarget> get inStoryOrder =>
      isNewestFirst([for (final t in this) t.episode]) ? reversed : this;
}
