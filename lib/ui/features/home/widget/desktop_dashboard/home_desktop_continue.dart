import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:forui_hooks/forui_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:miru_alpha/model/home_banner_model.dart' show stripHtml;
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/user_data.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/home/home_stage_provider.dart';
import 'package:miru_alpha/ui/core/core/image_widget.dart';
import 'package:miru_alpha/ui/core/core/toast.dart';
import 'package:miru_alpha/ui/core/widget/miru_card.dart';
import 'package:miru_alpha/ui/features/extension/widget/extension_icon.dart';
import 'package:miru_alpha/ui/features/history_favorite/shared/list_helpers.dart';
import 'package:miru_alpha/ui/features/home/widget/dashboard/home_section_header.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/display_title.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_cover_fallback.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_dashboard.dart';
import 'package:miru_alpha/ui/features/home/widget/desktop_dashboard/home_desktop_filter.dart';
import 'package:miru_alpha/ui/features/search/widget/desktop_result_card.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/watch/history_session.dart';

double _progressOf(History h) =>
    h.totalProgress > 0 ? (h.progress / h.totalProgress).clamp(0.0, 1.0) : 0.0;

/// Same threshold as the detail page's "watched".
bool isHistoryFinished(History h) => _progressOf(h) >= 0.95;

/// Resume order: unfinished first, each part newest first ([rows] order).
List<History> continueOrder(List<History> rows) => [
  ...rows.where((h) => !isHistoryFinished(h)),
  ...rows.where(isHistoryFinished),
];

/// Last number in an episode name: "Vol.3 Chapter 12.5" is 12.5.
double? _episodeNumber(String name) {
  final all = RegExp(r'\d+(?:\.\d+)?').allMatches(name);
  return all.isEmpty ? null : double.tryParse(all.last[0]!);
}

/// Whether [urls] runs newest first, by the numbers in the names. A list
/// without usable numbers counts as oldest first.
bool isNewestFirst(List<ExtensionEpisode> urls) {
  var down = 0, up = 0;
  double? previous;
  for (final e in urls) {
    final n = _episodeNumber(e.name);
    if (n == null) continue;
    if (previous != null && n != previous) n < previous ? down++ : up++;
    previous = n;
  }
  return down > up;
}

/// The episode after [h] inside [detail], as a row that opens at its start.
/// Follows the story, not the list: some sources list newest first.
History? nextEpisodeOf(History h, Detail? detail) {
  if (detail == null) return null;
  final at = resolveHistoryEpisode(detail: detail, history: h);
  if (at == null) return null;
  final urls = detail.episodes![at.groupIndex].urls;
  final index = at.episodeIndex + (isNewestFirst(urls) ? -1 : 1);
  final next = index < 0 ? null : urls.elementAtOrNull(index);
  if (next == null) return null;
  return History(
    package: h.package,
    url: next.url,
    detailUrl: h.detailUrl,
    cover: h.cover,
    type: h.type,
    episodeGroupId: at.groupIndex,
    episodeId: index,
    title: h.title,
    episodeTitle: next.name,
    progress: 0,
    totalProgress: 0,
    date: h.date,
  );
}

/// Stage + queue. The queue lists what is in progress; pointing at (or
/// focusing) a row shows it on the stage, pressing it resumes.
class HomeDesktopContinue extends HookConsumerWidget {
  const HomeDesktopContinue({super.key});

  static const _height = 316.0;

  /// Whole rows beside the stage; the rest is one press away in History.
  static const _maxItems = 5;

  /// Pointer rest before the stage follows: crossing rows doesn't flicker.
  static const _previewDelay = Duration(milliseconds: 90);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = watchHomeType(ref);
    final loading = ref.watch(historyPageProvider.select((s) => s.loading));
    final items = continueOrder(watchHomeHistory(ref)).take(_maxItems).toList();

    final previewed = useState<HistorySeriesKey?>(null);
    final timer = useRef<Timer?>(null);
    // a new type starts on its own first title
    useEffect(() {
      previewed.value = null;
      return () => timer.value?.cancel();
    }, [type]);
    void preview(History h, {bool now = false}) {
      timer.value?.cancel();
      if (now) {
        previewed.value = historySeriesKey(h);
        return;
      }
      timer.value = Timer(_previewDelay, () {
        if (context.mounted) previewed.value = historySeriesKey(h);
      });
    }

    if (items.isEmpty && !loading) return const SizedBox.shrink();
    final staged = items
        .where((h) => historySeriesKey(h) == previewed.value)
        .firstOrNull;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5);

    return Padding(
      padding: const EdgeInsets.only(bottom: kDesktopSectionGap),
      child: SizedBox(
        height: _height * scale,
        child: items.isEmpty
            ? const SearchSkeletonPulse(child: SearchSkeletonBlock(radius: 14))
            : LayoutBuilder(
                builder: (context, constraints) {
                  final stage = _Stage(item: staged ?? items.first);
                  if (items.length == 1) return stage;
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [
                      Expanded(child: stage),
                      SizedBox(
                        width: constraints.maxWidth < 860 ? 248 : 320,
                        child: _Queue(
                          items: items,
                          staged: staged ?? items.first,
                          onPreview: preview,
                          onLeave: () => timer.value?.cancel(),
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
    );
  }
}

/// Source's episode name; a bare number reads "Ep 12".
String _episodeName(History h) {
  final name = h.episodeTitle.trim();
  final bare = RegExp(r'^\d+(\.\d+)?$').hasMatch(name);
  if (name.isNotEmpty && !bare) return name;
  final n = {'n': bare ? name : '${h.episodeId + 1}'};
  return switch (h.extensionType) {
    ExtensionType.bangumi => 'home.episode_chip'.fill(n),
    ExtensionType.manga => 'home.chapter_chip'.fill(n),
    _ => 'home.volume_chip'.fill(n),
  };
}

/// "12m left" / "40% read" / "Finished".
String? _progressLabel(History h) => switch (h) {
  _ when isHistoryFinished(h) => 'home.finished'.i18n,
  _ when h.totalProgress <= 0 => null,
  _ when h.extensionType == ExtensionType.bangumi => 'home.time_left'.fill({
    'n': '${((h.totalProgress - h.progress) / 60).ceil()}',
  }),
  _ => 'home.percent_read'.fill({
    'percent': '${(_progressOf(h) * 100).round()}%',
  }),
};

void _openDetail(BuildContext context, WidgetRef ref, History h) {
  final meta = findMeta(ref, h.package);
  if (meta == null) {
    showSimpleToast('common.package_not_found'.i18n);
    return;
  }
  openDetail(context, meta, h.detailUrl);
}

Future<void> _play(BuildContext context, WidgetRef ref, History h) =>
    openHistoryWatchSession(context: context, ref: ref, history: h);

/// Unfinished: back into the episode. Finished: the next one, or the detail
/// page when there is none.
void _continue(BuildContext context, WidgetRef ref, History h) {
  if (!isHistoryFinished(h)) {
    _play(context, ref, h);
    return;
  }
  final next = nextEpisodeOf(
    h,
    ref.read(homeStageDetailProvider(historySeriesKey(h))).value,
  );
  next == null ? _openDetail(context, ref, h) : _play(context, ref, next);
}

/// Drops the series from history; undo puts every row back.
void _remove(WidgetRef ref, History h) {
  final notifier = ref.read(historyPageProvider.notifier);
  final key = historySeriesKey(h);
  final rows = [
    for (final row in ref.read(historyPageProvider).history)
      if (historySeriesKey(row) == key) row,
  ];
  notifier.deleteHistorySeries(h);
  showUndoToast(
    title: 'home.removed_from_continue'.i18n,
    icon: FLucideIcons.trash2,
    onUndo: () async {
      for (final row in rows) {
        await notifier.addHistory(row);
      }
    },
  );
}

class _Cover extends StatelessWidget {
  const _Cover({required this.item, required this.radius});

  final History item;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: AspectRatio(
      aspectRatio: 2 / 3,
      child: ImageWidget(
        imageUrl: item.cover ?? '',
        fit: BoxFit.cover,
        borderRadius: 0,
        loadingChild: const SearchSkeletonBlock(radius: 0),
        errChild: HomeCoverFallback(
          icon: extensionTypeIcon(item.extensionType),
        ),
      ),
    ),
  );
}

/// The staged title: cover, where it stopped, one way back in. The button
/// keeps its place while titles swap above it.
class _Stage extends ConsumerWidget {
  const _Stage({required this.item});

  final History item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref
        .watch(homeStageDetailProvider(historySeriesKey(item)))
        .value;
    final fade = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 220);
    Widget swap(Widget child) => AnimatedSwitcher(
      duration: fade,
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.expand, children: [...previous, ?current]),
      child: KeyedSubtree(key: ValueKey(historySeriesKey(item)), child: child),
    );

    return MiruCard(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(child: swap(_Backdrop(cover: item.cover))),
          Padding(
            padding: const EdgeInsets.all(20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // the cover yields before the text does
                final coverWidth = (constraints.maxWidth * 0.36).clamp(
                  96.0,
                  constraints.maxHeight * 2 / 3,
                );
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 24,
                  children: [
                    SizedBox(
                      width: coverWidth,
                      // full height: both edges carry the text column
                      height: constraints.maxHeight,
                      // covers open the detail page everywhere
                      child: FTappable(
                        onPress: () => _openDetail(context, ref, item),
                        semanticsLabel: 'home.details'.i18n,
                        child: swap(_Cover(item: item, radius: 10)),
                      ),
                    ),
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 520),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: swap(
                                _StageText(
                                  item: item,
                                  synopsis: stripHtml(detail?.desc)
                                      .replaceAll(RegExp(r'\s+'), ' ')
                                      .trim(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            FDeterminateProgress(value: _progressOf(item)),
                            const SizedBox(height: 16),
                            _StageActions(
                              key: ValueKey(historySeriesKey(item)),
                              item: item,
                              next: nextEpisodeOf(item, detail),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Title, where it stopped, synopsis: hangs from the cover's top edge, as the
/// actions rest on its bottom edge. The slack sits between the two.
class _StageText extends StatelessWidget {
  const _StageText({required this.item, required this.synopsis});

  final History item;

  /// Three lines at most; empty hides it.
  final String synopsis;

  @override
  Widget build(BuildContext context) {
    final color = context.theme.colors.foreground;
    final typography = context.theme.typography.body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            displayTitle(item.title),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            // glyphs, not line spacing, meet the cover's edge
            textHeightBehavior: const TextHeightBehavior(
              applyHeightToFirstAscent: false,
            ),
            style: typography.xl2.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.3,
              color: color,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          [_episodeName(item), ?_progressLabel(item)].join('  ·  '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: typography.sm.copyWith(
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
        if (synopsis.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            synopsis,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: typography.sm.copyWith(color: color, height: 1.5),
          ),
        ],
      ],
    );
  }
}

/// One solid button, quiet ones beside it; the menu holds the rare removal.
class _StageActions extends HookConsumerWidget {
  const _StageActions({super.key, required this.item, required this.next});

  final History item;
  final History? next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.theme.colors;
    final menu = useFPopoverController();
    final next = this.next;
    final finished = isHistoryFinished(item);
    final (icon, label, onPress) = switch (next) {
      _ when !finished => (
        FLucideIcons.play,
        'home.resume'.i18n,
        () => _play(context, ref, item),
      ),
      final next? => (
        FLucideIcons.play,
        'home.play_next'.fill({'name': _episodeName(next)}),
        () => _play(context, ref, next),
      ),
      null => (
        FLucideIcons.listVideo,
        'home.pick_next'.i18n,
        () => _openDetail(context, ref, item),
      ),
    };

    final skip = finished ? null : next;
    void details() => _openDetail(context, ref, item);

    return LayoutBuilder(
      builder: (context, constraints) {
        // visible while they fit; only a narrow stage folds them away
        final room =
            constraints.maxWidth / MediaQuery.textScalerOf(context).scale(1);
        final showDetails = room >= 250;
        final showSkip = room >= 390;
        return Row(
          spacing: 8,
          children: [
            // own width first; the slack below takes the rest
            ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: showDetails
                    ? constraints.maxWidth * 0.55
                    : constraints.maxWidth - 52,
              ),
              child: FButton(
                mainAxisSize: .min,
                onPress: onPress,
                prefix: Icon(icon),
                child: Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            if (showDetails)
              FButton(
                variant: .ghost,
                mainAxisSize: .min,
                onPress: details,
                child: Text('home.details'.i18n),
              ),
            // fills the slack, so arriving late moves nothing
            Expanded(
              child: showSkip && skip != null
                  ? Align(
                      alignment: Alignment.centerLeft,
                      child: FButton(
                        variant: .ghost,
                        mainAxisSize: .min,
                        onPress: () => _play(context, ref, skip),
                        child: Flexible(
                          child: Text(
                            'home.play_next'.fill({'name': _episodeName(skip)}),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            FPopoverMenu(
              control: .managed(controller: menu),
              menuAnchor: .bottomRight,
              childAnchor: .topRight,
              menu: [
                FItemGroup(
                  children: [
                    if (!showDetails)
                      FItem(
                        prefix: const Icon(FLucideIcons.info),
                        title: Text('home.details'.i18n),
                        onPress: () {
                          menu.hide();
                          details();
                        },
                      ),
                    if (!showSkip && skip != null)
                      FItem(
                        prefix: const Icon(FLucideIcons.skipForward),
                        title: Text(
                          'home.play_next'.fill({'name': _episodeName(skip)}),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPress: () {
                          menu.hide();
                          _play(context, ref, skip);
                        },
                      ),
                    FItem(
                      prefix: Icon(
                        FLucideIcons.trash2,
                        color: colors.destructive,
                      ),
                      title: Text(
                        'home.remove_from_continue'.i18n,
                        style: TextStyle(color: colors.destructive),
                      ),
                      onPress: () {
                        menu.hide();
                        _remove(ref, item);
                      },
                    ),
                  ],
                ),
              ],
              child: FButton.icon(
                variant: .ghost,
                onPress: menu.toggle,
                child: Icon(
                  FLucideIcons.ellipsis,
                  semanticLabel: 'home.more_actions'.i18n,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The cover, blurred past recognition under an even card-coloured veil: hue
/// only, so text contrast holds anywhere on the stage.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.cover});

  final String? cover;

  @override
  Widget build(BuildContext context) {
    final url = cover ?? '';
    if (url.isEmpty) return const SizedBox.shrink();
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: 60,
              sigmaY: 60,
              tileMode: TileMode.mirror,
            ),
            child: ImageWidget(
              imageUrl: url,
              fit: BoxFit.cover,
              borderRadius: 0,
              loadingChild: const SizedBox.shrink(),
              errChild: const SizedBox.shrink(),
            ),
          ),
          ColoredBox(color: context.theme.colors.card.withValues(alpha: 0.86)),
        ],
      ),
    );
  }
}

/// Everything in progress, one compact row each.
class _Queue extends StatelessWidget {
  const _Queue({
    required this.items,
    required this.staged,
    required this.onPreview,
    required this.onLeave,
  });

  final List<History> items;
  final History staged;
  final void Function(History item, {bool now}) onPreview;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      HomeSectionHeader(
        title: 'home.continue_reading'.i18n,
        trailing: HomeSectionAction(
          label: 'common.history'.i18n,
          onPress: () => context.push('/home/history'),
        ),
      ),
      const SizedBox(height: 8),
      Expanded(
        child: Consumer(
          builder: (context, ref, _) => FItemGroup(
            children: [
              for (final h in items)
                FItem(
                  key: ValueKey(historySeriesKey(h)),
                  selected: historySeriesKey(h) == historySeriesKey(staged),
                  onHoverChange: (hovering) =>
                      hovering ? onPreview(h) : onLeave(),
                  onFocusChange: (focused) {
                    if (focused) onPreview(h, now: true);
                  },
                  onPress: () => _continue(context, ref, h),
                  prefix: SizedBox(
                    height: 42,
                    child: _Cover(item: h, radius: 4),
                  ),
                  title: Text(
                    displayTitle(h.title),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    [_episodeName(h), ?_progressLabel(h)].join('  ·  '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    // item subtitle default: 10px on desktop, and its grey
                    // is 3.9:1 on the light selected row
                    style: TextStyle(
                      color: Color.lerp(
                        context.theme.colors.mutedForeground,
                        context.theme.colors.foreground,
                        0.3,
                      ),
                      fontSize: context.theme.typography.body.xs.fontSize,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}
