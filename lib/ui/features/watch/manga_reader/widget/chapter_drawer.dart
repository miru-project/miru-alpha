import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/home/history_page_provider.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/ui/core/scaffold/page_gutter.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_filter_bar.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_group_sheet.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_list_empty.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_rail.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/flat_episode_row.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/mobile_detail_tile.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/chapter_drawer_bar.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_sheet.dart';
import 'package:miru_alpha/utils/core/episode_label.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/router/page_entry.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/watch/episode_story.dart';
import 'package:miru_alpha/utils/watch/history_label.dart';

/// Opens the chapter list as a FORUI modal sheet and resolves once dismissed.
///
/// The drawer's reader state arrives as plain values and goes back out through
/// a callback, so it holds no reference to a provider that may already have been
/// disposed by the time the sheet builds — a sheet outlives the screen that
/// opened it.
Future<void> showChapterDrawer(
  BuildContext context, {
  required EpisodeNotifierProvider epProvider,

  /// 1-based position within the open chapter, in the unit the reader navigates
  /// (manga pages, novel lines). Zero when nothing has been read yet.
  required int openPosition,

  /// Total units in the open chapter, in the same unit as [openPosition].
  required int openTotal,
}) {
  return showFSheet<void>(
    context: context,
    side: .btt,
    // The sheet's own size cap is out of the picture: the
    // [DraggableScrollableSheet] inside owns grow/collapse so the LIST drags
    // the sheet with it — pulling the list at its top edge collapses and then
    // dismisses the sheet, the way a scrollable material bottom sheet behaves.
    // FORUI's own doc: a scrollable child wants `mainAxisMaxRatio: null`.
    mainAxisMaxRatio: null,
    builder: (context) => _ChapterDrawer(
      epProvider: epProvider,
      openPosition: openPosition,
      openTotal: openTotal,
    ),
  );
}

class _ChapterDrawer extends StatelessWidget {
  const _ChapterDrawer({
    required this.epProvider,
    required this.openPosition,
    required this.openTotal,
  });

  final EpisodeNotifierProvider epProvider;
  final int openPosition;
  final int openTotal;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      // Open at the ~90% cap the sheet used to have. Dragging the list at its
      // top edge collapses toward [minChildSize], where FORUI's sheet closes
      // it (it listens for the sheet's own min-extent notification).
      minChildSize: 0.5,
      initialChildSize: 0.9,
      maxChildSize: 0.9,
      builder: (context, scrollController) => _ChapterSheetBody(
        epProvider: epProvider,
        openPosition: openPosition,
        openTotal: openTotal,
        scrollController: scrollController,
      ),
    );
  }
}

/// Handle, heading, search, shortcuts and the chapters, in story order like the
/// detail page's list. Looking around never leaves the open chapter: only a
/// tapped row does.
class _ChapterSheetBody extends HookConsumerWidget {
  const _ChapterSheetBody({
    required this.epProvider,
    required this.openPosition,
    required this.openTotal,
    required this.scrollController,
  });

  final EpisodeNotifierProvider epProvider;
  final int openPosition;
  final int openTotal;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final param = epProvider.argument as WatchParams;
    final package = param.meta.packageName;
    final epState = ref.watch(epProvider);
    final groups = epState.epGroup;
    int clampGroup(int i) => i.clamp(0, math.max(0, groups.length - 1));
    final openGroup = clampGroup(epState.selectedGroupIndex);

    // the group looked at, not the one read
    final browsed = useState(openGroup);
    final group = clampGroup(browsed.value);
    final urls =
        groups.elementAtOrNull(group)?.urls ?? const <ExtensionEpisode>[];
    final openIndex = group == openGroup ? epState.selectedEpisodeIndex : null;

    final history = ref.watch(historyPageProvider.select((s) => s.history));
    final rows = useMemoized(
      () => {
        for (final h in history)
          if (h.package == package) h.url: h,
      },
      [history, package],
    );
    final story = useMemoized(() => storyOrder(urls), [urls]);
    final ordinals = useMemoized(
      () => !urls.every((e) => saysOwnNumber(e.name)),
      [urls],
    );

    // the detail page's own setting: one order for both lists
    final reversed = useState(
      MiruSettings.getSettingSync<bool>(SettingKey.detailNewestFirst),
    );
    final unread = useState(false);
    // the whole value: an IME's composing text must survive the rebuild
    final query = useState(TextEditingValue.empty);
    final needle = query.value.text.trim().toLowerCase();

    // places in the story, as listed
    final shown = useMemoized(() {
      final places = [
        for (final (at, index) in story.indexed)
          if ((needle.isEmpty ||
                  urls[index].name.toLowerCase().contains(needle)) &&
              (!unread.value ||
                  index == openIndex ||
                  switch (rows[urls[index].url]) {
                    final h? => !isHistoryFinished(h),
                    null => true,
                  }))
            at,
      ];
      return reversed.value ? places.reversed.toList() : places;
    }, [story, needle, unread.value, reversed.value, rows, openIndex]);
    final narrowed = unread.value || needle.isNotEmpty;

    final extent = FlatEpisodeRow.extentOf(context);
    int rowOfOpen() =>
        openIndex == null ? -1 : shown.indexOf(story.indexOf(openIndex));

    // rows are all as tall, so any of them can be gone to without building
    // the ones before it; [lead] rows stay above it
    void goTo(int Function() row, {int lead = 0}) => WidgetsBinding.instance
      ..ensureVisualUpdate()
      ..addPostFrameCallback((_) {
        if (!context.mounted || !scrollController.hasClients) return;
        final position = scrollController.position;
        final to = math.max(0, row() - lead) * extent;
        position.jumpTo(to.clamp(0.0, position.maxScrollExtent));
      });
    // read after the rebuild, when it is the new list's
    final latest = useRef<int Function(int? range)>((_) => 0);
    latest.value = (range) => range == null
        ? rowOfOpen()
        : shown.indexWhere((at) => EpisodeRange.of(at) == range);

    void locate() => goTo(() => latest.value(null), lead: 2);
    // opens on the chapter being read, and stays with it when the order turns
    useEffect(() {
      locate();
      return null;
    }, [reversed.value, group]);

    final range = useValueNotifier(0);
    useEffect(() {
      void look() {
        if (!scrollController.hasClients || shown.isEmpty) return;
        final position = scrollController.position;
        if (!position.hasContentDimensions) return;
        // a short last range never reaches the top: the end counts as it
        final end =
            position.pixels > 0 &&
            position.pixels >= position.maxScrollExtent - 1;
        final row = end
            ? shown.length - 1
            : (position.pixels / extent + 0.5).floor();
        range.value = EpisodeRange.of(shown[row.clamp(0, shown.length - 1)]);
      }

      scrollController.addListener(look);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) look();
      });
      return () => scrollController.removeListener(look);
    }, [scrollController, shown, extent]);

    void tick() => context.theme.hapticFeedback.selectionClick();
    void showAll() {
      unread.value = false;
      query.value = TextEditingValue.empty;
    }

    Future<void> pickGroup() async {
      tick();
      final picked = await showEpisodeGroupSheet(
        context,
        groups: groups,
        selected: group,
        history: rows.values.toList(),
        video: false,
      );
      if (picked == null || !context.mounted) return;
      showAll();
      browsed.value = picked;
    }

    final detail = useMemoized(
      () => Detail(
        title: param.name,
        cover: param.detailImageUrl,
        episodes: groups,
        detailUrl: param.detailUrl,
        package: package,
      ),
      [groups],
    );

    void open(int index) {
      ref.read(epProvider.notifier).selectEpisode(group, index);
      Navigator.of(context).maybePop();
    }

    final openUrls =
        groups.elementAtOrNull(openGroup)?.urls ?? const <ExtensionEpisode>[];
    final openAt = epState.selectedEpisodeIndex;

    return ReaderSheetPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ReaderSheetHandle(onPress: () => Navigator.of(context).maybePop()),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: kPageGutter),
            child: EpisodeRail(
              groups: groups,
              selectedGroup: group,
              onGroups: pickGroup,
              count: urls.length,
              video: false,
              reversed: reversed.value,
              onReverse: () {
                tick();
                reversed.value = !reversed.value;
                MiruSettings.setSettingSync(
                  SettingKey.detailNewestFirst,
                  '${reversed.value}',
                );
              },
            ),
          ),
          if (EpisodeFilterBar.worthIt(urls.length)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(
                kPageGutter,
                4,
                kPageGutter,
                4,
              ),
              child: FTextField(
                hint: 'reader.manga.filter_chapters'.i18n,
                control: FTextFieldControl.lifted(
                  value: query.value,
                  onChange: (value) => query.value = value,
                ),
                clearable: (_) => query.value.text.isNotEmpty,
              ),
            ),
            ValueListenableBuilder(
              valueListenable: range,
              builder: (context, at, _) => ChapterDrawerBar(
                count: urls.length,
                openNumber: openAt < openUrls.length
                    ? episodeNumberAt(openUrls, openAt)
                    : '',
                onLocate: () {
                  tick();
                  showAll();
                  browsed.value = openGroup;
                  locate();
                },
                unread: unread.value,
                onUnread: () {
                  tick();
                  unread.value = !unread.value;
                  locate();
                },
                range: narrowed ? null : at,
                onRange: (i) {
                  tick();
                  showAll();
                  goTo(() => latest.value(i));
                },
                reversed: reversed.value,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Expanded(
            child: shown.isEmpty
                // scrolls, so the sheet still drags
                ? SingleChildScrollView(
                    controller: scrollController,
                    child: unread.value && needle.isEmpty
                        ? const EpisodeFilterEmpty(kind: .unseen)
                        : Padding(
                            padding: const EdgeInsets.all(32),
                            child: Center(
                              child: Text(
                                'reader.manga.no_chapters'.i18n,
                                style: context.theme.typography.body.sm
                                    .copyWith(
                                      color:
                                          context.theme.colors.mutedForeground,
                                    ),
                              ),
                            ),
                          ),
                  )
                : RawScrollbar(
                    controller: scrollController,
                    interactive: true,
                    thickness: 4,
                    radius: const Radius.circular(2),
                    minThumbLength: 48,
                    thumbColor: context.theme.colors.mutedForeground.withValues(
                      alpha: 0.6,
                    ),
                    child: ListView.builder(
                      controller: scrollController,
                      itemExtent: extent,
                      padding: EdgeInsets.fromLTRB(
                        kPageGutter - kFlatRowInset,
                        0,
                        kPageGutter - kFlatRowInset,
                        MediaQuery.paddingOf(context).bottom + 8,
                      ),
                      itemCount: shown.length,
                      itemBuilder: (context, i) {
                        final at = shown[i];
                        final index = story[at];
                        final isOpen = index == openIndex;
                        return FlatEpisodeRow(
                          key: ValueKey(urls[index].url),
                          last: i == shown.length - 1,
                          // the detail page's own tile, menu and download too
                          child: MobileDetailTile(
                            item: urls[index],
                            idx: index,
                            position: at + 1,
                            selectedGpIndex: group,
                            detail: detail,
                            meta: param.meta,
                            detailUrl: param.detailUrl,
                            detailPr: param.detailPr,
                            history: isOpen
                                ? _live(param, urls[index], index, group)
                                : rows[urls[index].url],
                            flat: true,
                            selected: isOpen,
                            ordinal: ordinals,
                            onPress: () => open(index),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  /// Where the reader is now: the saved row is only written on leaving.
  History? _live(
    WatchParams param,
    ExtensionEpisode at,
    int index,
    int group,
  ) => openTotal <= 0
      ? null
      : History(
          title: param.name,
          package: param.meta.packageName,
          type: param.type.name,
          episodeGroupId: group,
          episodeId: index,
          progress: openPosition,
          totalProgress: openTotal,
          episodeTitle: at.name,
          url: at.url,
          detailUrl: param.detailUrl,
          date: DateTime.now(),
        );
}
