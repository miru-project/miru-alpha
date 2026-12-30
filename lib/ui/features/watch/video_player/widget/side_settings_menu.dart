import 'package:collection/collection.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/video_player_provider.dart';
import 'package:miru_alpha/ui/core/core/miru_expandable_tabs.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/eq_bars.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/ui/features/setting/setting_player.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_overlay_atoms.dart';
import 'package:miru_alpha/ui/features/watch/video_player/widget/player_tip.dart';
import 'package:miru_alpha/ui/features/setting/widget/setting_base_tile.dart';
import 'package:miru_alpha/miru_core/proto/generate/proto/extension_model.pb.dart'
    as pb_extension;
import 'package:miru_alpha/utils/core/device_util.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/primary_ink.dart';
import 'package:miru_alpha/utils/watch/preferred_resolution.dart';
import 'package:miru_alpha/utils/watch/video_upscale.dart';

/// The player's settings content: episodes / mirrors (v2 only) / resolution
/// / subtitles as tabs with real selected states. One content model for
/// every mounting surface — the bar itself differs: the portrait watch page
/// opens it in a bottom sheet with the normal labelled [FTabs] bar, while
/// the landscape docked panel keeps the space-saving expandable bar (the
/// sheet ([showPlayerSettingsSheet]), the fullscreen player docks it as a
/// side panel ([SideSettingsMenu]).
///
/// Selection marks read the state that actually exists: episodes from the
/// episode provider, subtitles from `selectedSubtitleIndex`, quality and
/// mirrors by matching the live controller URL. A tab with nothing to show
/// renders a localized empty row, never a blank pane.
///
/// Tab bar = [MiruExpandableTabs] (the mobile download page's bar): the
/// active tab expands to icon + label, the unused ones collapse to a bare
/// icon thumb.
class PlayerSettingsTabs extends HookConsumerWidget {
  const PlayerSettingsTabs({
    super.key,
    required this.vidPr,
    required this.epProvider,
    required this.meta,
    required this.onClose,
    this.initialTab = 0,
    this.showEpisodes = true,
    this.expandable = true,
    this.leading,
    this.onTab,
  });

  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;
  final ExtensionMeta meta;
  final VoidCallback onClose;

  /// The tab the sheet opens on — the viewport's chips deep-link here
  /// (quality chip → Resolution, subtitle pill → Subtitle, mirror chip →
  /// Mirrors).
  final int initialTab;

  /// Portrait watch sheets drop the Episodes tab entirely — the base page
  /// already lists episodes, so keeping it here only duplicated the info.
  /// Landscape side panels keep it.
  final bool showEpisodes;

  /// The docked landscape panel collapses the bar to icons to keep content
  /// space; the portrait sheet mounts the normal [FTabs] bar instead — the
  /// sheet has the room and a collapsing icon bar reads as broken there.
  final bool expandable;

  /// Optional action rendered at the tab bar's leading edge (the docked
  /// panel's close X); the sheet passes nothing.
  final Widget? leading;

  /// Told about every tab the viewer picks.
  final ValueChanged<int>? onTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final qualityMap = ref.watch(vidPr.select((s) => s.qualityMap));
    final v2watch = ref.watch(vidPr.select((s) => s.v2watch));
    // The stream the controller is actually playing — the selection mark
    // for quality and mirror tiles (no dedicated state field exists).
    ref.watch(vidPr.select((s) => s.playbackEpoch));
    final playingUrl = ref.read(vidPr.notifier).vidController.dataSource;

    final entries = [
      if (showEpisodes)
        (
          icon: FLucideIcons.tv,
          label: 'media.episodes'.i18n,
          child: EqBarsPlayback(
            playing: ref.watch(vidPr.select((s) => s.isPlaying)),
            child: _EpisodeSection(
              vidPr: vidPr,
              epProvider: epProvider,
              meta: meta,
              onClose: onClose,
            ),
          ),
        ),
      if (v2watch != null && v2watch.groups.isNotEmpty)
        (
          icon: FLucideIcons.layers,
          label: 'watch.tab_mirror'.i18n,
          child: _MirrorSection(
            v2watch: v2watch,
            vidPr: vidPr,
            meta: meta,
            playingUrl: ref.read(vidPr.notifier).mirrorUrl,
            onClose: onClose,
          ),
        ),
      (
        icon: FLucideIcons.ratio,
        label: 'watch.tab_resolution'.i18n,
        child: _ResolutionSection(
          vidPr: vidPr,
          qualityMap: qualityMap,
          playingUrl: playingUrl,
          onClose: onClose,
        ),
      ),
      (
        icon: FLucideIcons.captions,
        label: 'watch.tab_subtitle'.i18n,
        child: _SubtitleSection(vidPr: vidPr, onClose: onClose),
      ),
      (
        // Speed lives in the sheet since the header's speed pill retired —
        // one surface owns every playback setting. The tab label is the
        // family's short form ("watch.tab_speed"): the full "Playback
        // speed" string painted past its tab slot on a phone (the sheet
        // review's clipped last-tab finding).
        icon: FLucideIcons.gauge,
        label: 'watch.tab_speed'.i18n,
        child: _SpeedSection(vidPr: vidPr, onClose: onClose),
      ),
    ];

    // Clamp the deep-link index so a stale caller (or a portrait sheet that
    // dropped the Episodes tab) can never hand the bar an out-of-range
    // initial.
    final safeInitial = entries.isEmpty
        ? 0
        : initialTab.clamp(0, entries.length - 1);
    final selectedIndex = useState(safeInitial);
    useEffect(() {
      selectedIndex.value = safeInitial;
      return null;
    }, [initialTab]);

    // The portrait sheet's normal tab bar — the icon-labelled bar the sheet
    // had before the space-saving docked variant: every item stays visible,
    // selection managed by FTabs itself (deep-linked via `initial`).
    if (!expandable) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: FTabs(
          // Lifted control: parent-owned index survives the rebuilds the tap's
          // setState triggers (a fresh `.managed(initial:)` each build would
          // reset the selection back to the deep-linked pane).
          control: .lifted(
            index: selectedIndex.value,
            onChange: (i) => selectedIndex.value = i,
          ),
          // The panes are scrollables — they need the sheet's bounded height,
          // not FTabs' hug-content sizing.
          expands: true,
          children: [
            for (final entry in entries)
              FTabEntry(
                // four names don't fit a phone; each pane is titled anyway
                label: entries.length > 3
                    ? Icon(entry.icon, semanticLabel: entry.label)
                    : Text(entry.label),
                child: entry.child,
              ),
          ],
        ),
      );
    }

    return Column(
      // NOT stretched: the bar hug-fits its thumbs and centers in the
      // remaining width — no empty slab wings in the ~300px panel. The
      // panes still fill the width via the Expanded stack below.
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 16, 0),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 4)],
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      // finger-sized where the panel is wide enough, always
                      // one row; the open tab takes what the icons leave
                      final others = entries.length - 1;
                      final icon = ((box.maxWidth - 10 - 116) / others - 2)
                          .clamp(30.0, 44.0);
                      return MiruExpandableTabs(
                        selectedIndex: selectedIndex.value,
                        onIndexChanged: (i) {
                          selectedIndex.value = i;
                          onTab?.call(i);
                        },
                        height: 38,
                        iconSize: 20,
                        collapsedWidth: icon,
                        expandedWidth: (box.maxWidth - (icon + 2) * others - 10)
                            .clamp(30.0, 150.0),
                        gap: 2,
                        children: [
                          for (final entry in entries)
                            MiruExpandableTabEntry(
                              icon: Icon(entry.icon),
                              label: Text(entry.label),
                              wrap: (tab, {required active}) => PlayerTip(
                                entry.label,
                                below: true,
                                enabled: !active,
                                child: tab,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          // IndexedStack keeps each pane's scroll position alive across tab
          // switches (what FTabs' kept-alive children did).
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: IndexedStack(
              index: selectedIndex.value,
              children: [
                // hidden panes rest
                for (final (i, entry) in entries.indexed)
                  TickerMode(
                    enabled: i == selectedIndex.value,
                    child: entry.child,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// One labelled group of option tiles — the section shape every tab reuses
/// (the old accordion-in-tabs nesting is gone: a group is a label + tiles).
/// The tiles share the title's 14px inset: a full-bleed [FTileGroup] under
/// an inset title read as two misaligned layers in the sheet.
class _OptionGroup extends StatelessWidget {
  const _OptionGroup({this.title, required this.children});

  /// Null where the open tab already says it.
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title == null)
          const SizedBox(height: 16)
        else
          Padding(
            padding: const EdgeInsets.only(top: 16, bottom: 8),
            child: Text(
              title!,
              style: context.theme.typography.body.xs.copyWith(
                fontWeight: FontWeight.w500,
                color: context.theme.colors.mutedForeground,
              ),
            ),
          ),
        ...children,
      ],
    );
  }
}

/// The old stream plays on when the new one fails: say so.
Future<void> _trySwitch(Future<void> change) async {
  try {
    await change;
  } catch (_) {
    showSimpleToast('watch.switch_failed'.i18n);
  }
}

/// The picked row's check: forui paints no `selected` state inside a group.
Widget? _mark(BuildContext context, bool picked) => picked
    ? Icon(FLucideIcons.check, size: 16, color: context.theme.colors.primaryInk)
    : null;

/// The localized empty row a tab shows when its data is absent.
class _EmptyOptionList extends StatelessWidget {
  const _EmptyOptionList(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Text(
        message,
        style: context.theme.typography.body.xs.copyWith(
          color: context.theme.colors.mutedForeground,
        ),
      ),
    );
  }
}

/// Playback-speed tiles — the header's old speed pill retired into the
/// sheet so one surface owns every playback setting.
class _SpeedSection extends ConsumerWidget {
  const _SpeedSection({required this.vidPr, required this.onClose});

  final VideoPlayerNotifierProvider vidPr;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(vidPr.notifier);
    final current = ref.watch(vidPr.select((s) => s.speed));
    final speeds = notifier.speedList;

    String label(double s) => '${s % 1 == 0 ? s.toStringAsFixed(1) : s}x';

    return ListView(
      // Scrollable like the other panes: eight speed rows stacked in a plain
      // Column overflow their bounded tab body on shorter surfaces.
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        _OptionGroup(
          children: [
            FTileGroup.builder(
              count: speeds.length,
              tileBuilder: (context, i) => FTile(
                selected: speeds[i] == current,
                suffix: _mark(context, speeds[i] == current),
                title: Text(label(speeds[i])),
                onPress: () {
                  notifier.setSpeed(speeds[i]);
                  onClose();
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EpisodeSection extends HookConsumerWidget {
  const _EpisodeSection({
    required this.vidPr,
    required this.epProvider,
    required this.meta,
    required this.onClose,
  });

  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvider;
  final ExtensionMeta meta;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ep = ref.watch(epProvider);
    final notifier = ref.read(epProvider.notifier);

    if (ep.epGroup.isEmpty) {
      return _EmptyOptionList('media.no_episodes'.i18n);
    }

    final safeGroup = ep.selectedGroupIndex.clamp(0, ep.epGroup.length - 1);
    // Which group's episode list is displayed: starts on the playing group,
    // a group tap re-points it WITHOUT loading or closing; syncs back to
    // the playing group whenever playback crosses groups.
    final displayGroup = useState(safeGroup);
    useEffect(() {
      displayGroup.value = ep.selectedGroupIndex;
      return null;
    }, [ep.selectedGroupIndex]);
    final listed = ep.epGroup[displayGroup.value];

    // a long list opens on the playing episode
    final playingRow = useMemoized(GlobalKey.new);
    final open = ref.watch(vidPr.select((s) => s.showSettings));
    useEffect(() {
      if (!open) return null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final row = playingRow.currentContext;
        if (row != null && row.mounted) {
          Scrollable.ensureVisible(row, alignment: .4);
        }
      });
      return null;
    }, [open, ep.selectedGroupIndex, ep.selectedEpisodeIndex]);

    // Landscape has NO episode list under the fullscreen canvas — group
    // AND individual episode selection both live here, with the SAME rich
    // rows as the portrait watch list (MobileDetailTile: ordinals, watch
    // progress, download state, selection decoration, NOW badge).
    // real detail url: download state + offline copies resolve per row
    final detailUrl = notifier.detailUrl;
    final detail = Detail(
      title: ep.name,
      episodes: ep.epGroup,
      detailUrl: detailUrl,
      package: meta.packageName,
    );
    final histories = ref
        .watch(historyPageProvider)
        .history
        .where((h) => h.package == meta.packageName)
        .toList();
    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        // one group is no choice
        if (ep.epGroup.length > 1)
          _OptionGroup(
            title: 'watch.source'.i18n,
            children: [
              FTileGroup.builder(
                count: ep.epGroup.length,
                tileBuilder: (context, g) => FTile(
                  selected: g == displayGroup.value,
                  title: Text(
                    ep.epGroup[g].title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  suffix: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      Text(
                        'media.episodes_count'.i18n.fill({
                          'count': '${ep.epGroup[g].urls.length}',
                        }),
                        maxLines: 1,
                        style: context.theme.typography.body.xs.copyWith(
                          color: context.theme.colors.mutedForeground,
                        ),
                      ),
                      ?_mark(context, g == displayGroup.value),
                    ],
                  ),
                  onPress: () => displayGroup.value = g,
                ),
              ),
            ],
          ),
        _OptionGroup(
          title: ep.epGroup.length > 1 ? 'media.episodes'.i18n : null,
          children: [
            FTileGroup.builder(
              count: listed.urls.length,
              tileBuilder: (context, i) {
                final item = listed.urls[i];
                final active =
                    displayGroup.value == ep.selectedGroupIndex &&
                    i == ep.selectedEpisodeIndex;
                return MobileDetailTile(
                  key: active
                      ? playingRow
                      : ValueKey('panel-ep-${displayGroup.value}-$i'),
                  item: item,
                  idx: i,
                  position: i + 1,
                  selectedGpIndex: displayGroup.value,
                  detail: detail,
                  meta: meta,
                  detailUrl: detailUrl,
                  detailPr: null,
                  history: histories.firstWhereOrNull((h) => h.url == item.url),
                  selected: active,
                  onPress: () {
                    notifier.selectEpisode(displayGroup.value, i);
                    onClose();
                  },
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _MirrorSection extends ConsumerWidget {
  const _MirrorSection({
    required this.v2watch,
    required this.vidPr,
    required this.meta,
    required this.playingUrl,
    required this.onClose,
  });

  final pb_extension.ExtensionWatch v2watch;
  final VideoPlayerNotifierProvider vidPr;
  final ExtensionMeta meta;
  final String? playingUrl;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(vidPr.notifier);

    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 12),
      itemCount: v2watch.groups.length,
      itemBuilder: (context, groupIndex) {
        final group = v2watch.groups[groupIndex];
        return _OptionGroup(
          title: group.title,
          children: [
            FTileGroup.builder(
              count: group.mirrors.length,
              tileBuilder: (context, i) => FTile(
                selected: group.mirrors[i].url == playingUrl,
                suffix: _mark(context, group.mirrors[i].url == playingUrl),
                title: Text(
                  group.mirrors[i].name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onPress: () {
                  _trySwitch(
                    notifier.switchMirror(meta.packageName, group.mirrors[i]),
                  );
                  onClose();
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ResolutionSection extends ConsumerWidget {
  const _ResolutionSection({
    required this.vidPr,
    required this.qualityMap,
    required this.playingUrl,
    required this.onClose,
  });

  final VideoPlayerNotifierProvider vidPr;
  final Map<String, String> qualityMap;
  final String playingUrl;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The ladder is still in flight (V1 path): show a spinner row instead of
    // "No quality options", which reads as a broken source while the fetch is
    // merely slow. The row's tap does nothing until the ladder lands.
    final qualityLoading = ref.watch(vidPr.select((s) => s.qualityLoading));
    final notifier = ref.read(vidPr.notifier);

    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        if (qualityMap.isEmpty && !qualityLoading)
          _EmptyOptionList('watch.no_quality_options'.i18n)
        else
          _OptionGroup(
            children: [
              if (qualityMap.isEmpty)
                FTile(
                  enabled: false,
                  title: SizedBox(
                    width: 20,
                    height: 20,
                    child: FCircularProgress(),
                  ),
                )
              else
                FTileGroup.builder(
                  count: qualityMap.length,
                  tileBuilder: (context, i) {
                    final label = qualityMap.keys.elementAt(i);
                    return FTile(
                      selected: qualityMap[label] == playingUrl,
                      suffix: _mark(context, qualityMap[label] == playingUrl),
                      title: Text(label),
                      onPress: () {
                        _trySwitch(
                          notifier.changeVideoQuality(qualityMap[label]!),
                        );
                        onClose();
                      },
                    );
                  },
                ),
            ],
          ),
        if (VideoUpscale.supported)
          _UpscaleGroup(vidPr: vidPr, onClose: onClose),
      ],
    );
  }
}

/// Anime4K load and resolution for this video; the defaults are in the settings.
class _UpscaleGroup extends ConsumerWidget {
  const _UpscaleGroup({required this.vidPr, required this.onClose});

  final VideoPlayerNotifierProvider vidPr;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // size known once open, new with every stream
    final open = ref.watch(vidPr.select((s) => s.duration > Duration.zero));
    ref.watch(vidPr.select((s) => s.playbackEpoch));
    final notifier = ref.read(vidPr.notifier);
    final resolution = ref.watch(vidPr.select((s) => s.resolution));
    final plan = notifier.upscalePlan(resolution);
    final current = ref.watch(vidPr.select((s) => s.upscale));
    final loads = _OptionGroup(
      title: 'settings.player.upscale.name'.i18n,
      children: [
        // what it does to this video, or why it can't
        if (open && (plan == null || current != VideoUpscale.off))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              switch (plan) {
                null => 'settings.player.upscale.step.none'.i18n,
                (:final size, :final doublings) when doublings > 0 =>
                  'settings.player.upscale.step.enlarge'.i18n.fill({
                    'size': _pixels(size),
                  }),
                _ => 'settings.player.upscale.step.recover'.i18n,
              },
              style: context.theme.typography.body.xs.copyWith(
                color: context.theme.colors.mutedForeground,
              ),
            ),
          ),
        FTileGroup(
          children: [
            for (final u in VideoUpscale.values)
              FTile(
                selected: u == current,
                suffix: _mark(context, u == current),
                title: Text(u.title.i18n),
                subtitle: SettingDescription(u.information.i18n),
                onPress: () {
                  notifier.setUpscale(u);
                  onClose();
                },
              ),
          ],
        ),
      ],
    );
    // nothing to upscale without a load
    if (current == VideoUpscale.off || !open || plan == null) return loads;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        loads,
        _OptionGroup(
          title: 'settings.player.resolution.name'.i18n,
          children: [
            FTileGroup(
              children: [
                for (final r in PreferredResolution.options)
                  // smaller than this video = no choice
                  if (notifier.upscalePlan(r) case final it?
                      when it.doublings > 0 ||
                          r == resolution ||
                          r == PreferredResolution.none ||
                          r == PreferredResolution.auto)
                    FTile(
                      selected: r == resolution,
                      suffix: _mark(context, r == resolution),
                      title: Text(PreferredResolution.title(r).i18n),
                      subtitle: SettingDescription(_pixels(it.size)),
                      onPress: () {
                        notifier.setResolution(r);
                        onClose();
                      },
                    ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  static String _pixels(Size size) =>
      '${size.width.round()}x${size.height.round()}';
}

/// The subtitle pane host: the track list is the page, and the styling
/// controls live on a page of their own one tap deeper, with a back row to
/// return. A drill-down instead of an inline accordion keeps the track list
/// free of fifteen rows it does not need.
class _SubtitleSection extends HookWidget {
  const _SubtitleSection({required this.vidPr, required this.onClose});

  final VideoPlayerNotifierProvider vidPr;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final showStyling = useState(false);
    return showStyling.value
        ? _SubtitleStylingPage(
            vidPr: vidPr,
            onBack: () => showStyling.value = false,
          )
        : _SubtitleTrackPage(
            vidPr: vidPr,
            onClose: onClose,
            onOpenStyling: () => showStyling.value = true,
          );
  }
}

/// Track selection — the pane's landing page.
class _SubtitleTrackPage extends ConsumerWidget {
  const _SubtitleTrackPage({
    required this.vidPr,
    required this.onClose,
    required this.onOpenStyling,
  });

  final VideoPlayerNotifierProvider vidPr;
  final VoidCallback onClose;
  final VoidCallback onOpenStyling;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final subtitles = ref.watch(vidPr.select((s) => s.subtitlesRaw));
    final selected = ref.watch(vidPr.select((s) => s.selectedSubtitleIndex));
    final on = ref.watch(vidPr.select((s) => s.subtitleOn));
    final kind = ref.watch(vidPr.select((s) => s.subtitleTrackKind));
    final customize = ref.watch(
      vidPr.select(
        (_) => MiruSettings.getSetting<bool>(SettingKey.subtitleCustomized),
      ),
    );
    final notifier = ref.read(vidPr.notifier);

    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        _OptionGroup(
          children: [
            FTile(
              title: Text('settings.player.subtitle_appearance.name'.i18n),
              subtitle: SettingDescription(
                'settings.player.subtitle_appearance.information'.i18n,
              ),
              suffix: Icon(
                FLucideIcons.chevronRight,
                size: 16,
                color: context.theme.colors.mutedForeground,
              ),
              onPress: onOpenStyling,
            ),
          ],
        ),
        if (subtitles.isEmpty)
          _EmptyOptionList('watch.no_subtitles'.i18n)
        else
          _OptionGroup(
            children: [
              FTileGroup(
                children: [
                  FTile(
                    selected: !on,
                    suffix: _mark(context, !on),
                    title: Text('player_keys.off'.i18n),
                    onPress: () {
                      notifier.closeSubtitle();
                      onClose();
                    },
                  ),
                  for (final (i, track) in subtitles.indexed)
                    FTile(
                      selected: on && i == selected,
                      suffix: _mark(context, on && i == selected),
                      enabled:
                          !on ||
                          kind != SubtitleTrackKind.ass ||
                          customize == true ||
                          i != selected,
                      title: Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: track.language.trim().isEmpty
                          ? null
                          : SettingDescription(track.language),
                      onPress: () {
                        notifier.setSubSelectedIndex(i);
                        onClose();
                      },
                    ),
                ],
              ),
            ],
          ),
      ],
    );
  }
}

/// The styling page behind the Appearance & Styling row.
class _SubtitleStylingPage extends ConsumerWidget {
  const _SubtitleStylingPage({required this.vidPr, required this.onBack});

  final VideoPlayerNotifierProvider vidPr;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = ref.watch(vidPr.select((s) => s.subtitleTrackKind));
    final customize = ref.watch(
      vidPr.select(
        (_) => MiruSettings.getSetting<bool>(SettingKey.subtitleCustomized),
      ),
    );
    final notifier = ref.read(vidPr.notifier);
    // Only ASS carries its own look, so only there is a switch to override it.
    final isAss = kind == SubtitleTrackKind.ass;
    final touch = DeviceUtil.isMobile;
    // no track yet: the look is saved for the next one
    final styleEnabled = !isAss || customize == true;

    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FButton(
              variant: .ghost,
              size: .sm,
              mainAxisSize: .min,
              onPress: onBack,
              prefix: const Icon(FLucideIcons.chevronLeft),
              child: Text('settings.player.subtitle_appearance.name'.i18n),
            ),
          ),
        ),
        if (isAss)
          FTile(
            title: Text('settings.player.subtitle_customize.name'.i18n),
            subtitle: Text(
              'settings.player.subtitle_customize.information'.i18n,
              maxLines: 3,
            ),
            suffix: FSwitch(
              value: customize ?? false,
              onChange: (v) {
                MiruSettings.setSettingSync(
                  SettingKey.subtitleCustomized,
                  v.toString(),
                );
                notifier.reloadSubtitleTrack();
              },
            ),
          ),
        // Timing is separate: `subtitle.delay` is honoured on every track
        // type, including an unconverted ASS, so it stays live when the
        // styling groups below are gated.
        _OptionGroup(
          title: 'settings.player.subtitle_timing.name'.i18n,
          children: [
            FTileGroup(
              children: buildSubtitleTimingTiles(
                ref,
                vidPr: vidPr,
                isMobileLayout: touch,
              ),
            ),
          ],
        ),
        _OptionGroup(
          title: 'settings.player.subtitle_typography.name'.i18n,
          children: [
            FTileGroup(
              children: buildSubtitleTypographyTiles(
                ref,
                vidPr: vidPr,
                isMobileLayout: touch,
                enabled: styleEnabled,
              ),
            ),
          ],
        ),
        _OptionGroup(
          title: 'settings.player.subtitle_colors.name'.i18n,
          children: [
            FTileGroup(
              children: buildSubtitleColorTiles(
                ref,
                vidPr: vidPr,
                isMobileLayout: touch,
                enabled: styleEnabled,
              ),
            ),
          ],
        ),
        _OptionGroup(
          title: 'settings.player.subtitle_layout_section.name'.i18n,
          children: [
            FTileGroup(
              children: buildSubtitleLayoutTiles(
                ref,
                vidPr: vidPr,
                isMobileLayout: touch,
                enabled: styleEnabled,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Opens the settings content as a bottom sheet — the portrait watch
/// page's viewport chips mount it here instead of the in-viewport side
/// panel, which had to cram four tabs into the ~230px 16:9 box.
Future<void> showPlayerSettingsSheet(
  BuildContext context, {
  required VideoPlayerNotifierProvider vidPr,
  required EpisodeNotifierProvider epProvider,
  required ExtensionMeta meta,
  int initialTab = 0,
  bool showEpisodes = false,
}) {
  return showFSheet<void>(
    context: context,
    side: .btt,
    builder: (sheetContext) => SizedBox(
      height: MediaQuery.heightOf(context) * 0.62,
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(
          top: sheetContext.theme.style.borderRadius.xl.topLeft,
        ),
        child: ColoredBox(
          color: sheetContext.theme.colors.background,
          // inside the fill: it reaches the screen's end
          child: SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(top: 10, bottom: 6),
                    decoration: BoxDecoration(
                      color: sheetContext.theme.colors.border,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                // Sheet title — names the surface, same header treatment as
                // the cast sheet (body.lg + w600 over the handle).
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    'watch.playback_settings'.i18n,
                    style: sheetContext.theme.typography.body.lg.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: PlayerSettingsTabs(
                    vidPr: vidPr,
                    epProvider: epProvider,
                    meta: meta,
                    initialTab: initialTab,
                    showEpisodes: showEpisodes,
                    // The sheet has the room — normal labelled tab bar, not
                    // the docked panel's space-saving collapsing one.
                    expandable: false,
                    onClose: () => Navigator.of(sheetContext).pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// The fullscreen player's docked panel: the same tabbed content as the
/// portrait sheet, slid in from the right edge of the video surface.
class SideSettingsMenu extends ConsumerWidget {
  const SideSettingsMenu({
    super.key,
    required this.vidPr,
    required this.epProvdier,
    required this.width,
    required this.meta,
    this.stays = false,
  });

  /// Desktop: a pick shows its check and leaves the panel open.
  final bool stays;
  final VideoPlayerNotifierProvider vidPr;
  final EpisodeNotifierProvider epProvdier;
  final double width;
  final ExtensionMeta meta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The panel stays mounted while hidden: chips and tabs share this index,
    // so a chip always lands on its own pane.
    final settingsTab = ref.watch(vidPr.select((s) => s.settingsTab));
    return Container(
      width: width,
      // a cutout on this side
      padding: EdgeInsets.only(right: MediaQuery.paddingOf(context).right),
      decoration: BoxDecoration(
        color: context.theme.colors.background,
        border: Border(
          left: BorderSide(color: context.theme.colors.border, width: 1),
        ),
      ),
      child: PlayerSettingsTabs(
        vidPr: vidPr,
        epProvider: epProvdier,
        meta: meta,
        initialTab: settingsTab,
        onTab: ref.read(vidPr.notifier).openSettings,
        onClose: stays ? () {} : ref.read(vidPr.notifier).toggleSettings,
        // Close affordance riding the tab bar's leading edge: without it
        // the panel is a dead end until an episode is picked (the portrait
        // sheet keeps no X — it drags/backs away).
        leading: PlayerTip(
          'common.close'.i18n,
          below: true,
          child: PlayerCircleButton(
            onPress: ref.read(vidPr.notifier).toggleSettings,
            semanticLabel: 'common.close'.i18n,
            icon: const Icon(FLucideIcons.x, size: 20),
          ),
        ),
      ),
    );
  }
}
