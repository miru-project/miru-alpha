import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/watch/epidsode_provider.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_button.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_chapter_label.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_page_scrubber.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_top_bar.dart';
import 'package:miru_alpha/utils/core/i18n.dart';

/// Reader control panel: where am I, in the series and in the chapter.
///
/// Navigation only. Reading mode and brightness are set once and live in the
/// settings sheet, so the panel covers less of the page.
class ReaderBottomBar extends ConsumerWidget {
  const ReaderBottomBar({
    super.key,
    required this.mangaProvider,
    required this.epProvider,
    required this.onOpenChapters,
  });

  final MangaReaderProvider mangaProvider;
  final EpisodeNotifierProvider epProvider;
  final VoidCallback onOpenChapters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (page, totalPage, readMode) = ref.watch(
      mangaProvider.select((s) => (s.page, s.totalPage, s.readMode)),
    );
    final epState = ref.watch(epProvider);
    final group = epState.selectedGroupIndex;
    final index = epState.selectedEpisodeIndex;
    final episodes = epState.epGroup.isEmpty
        ? const <ExtensionEpisode>[]
        : epState.epGroup[group.clamp(0, epState.epGroup.length - 1)].urls;
    final reversed = readMode == MangaReadMode.rightToLeft;

    void step(int delta) =>
        ref.read(epProvider.notifier).selectEpisode(group, index + delta);

    // forward = the side the pages come from
    Widget skip({required bool left}) {
      final next = left == reversed;
      final enabled = next ? index < episodes.length - 1 : index > 0;
      return ReaderIconAction(
        icon: left ? FLucideIcons.skipBack : FLucideIcons.skipForward,
        tooltip: (next ? 'reader.manga.next' : 'reader.manga.previous').i18n,
        height: ReaderControlSize.touch,
        onPress: enabled ? () => step(next ? 1 : -1) : null,
      );
    }

    return ReaderChrome(
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: ReaderPageScrubber(
              page: page,
              totalPage: totalPage,
              episodeKey: '$group:$index',
              reversed: reversed,
              onScrub: ref.read(mangaProvider.notifier).jumpTo,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              skip(left: true),
              const SizedBox(width: 8),
              Expanded(
                child: _ChapterButton(
                  onPress: onOpenChapters,
                  child: ReaderChapterLabel(
                    label: episodes.isEmpty
                        ? 'reader.manga.chapters'.i18n
                        : episodes[index.clamp(0, episodes.length - 1)].name,
                    group: group,
                    index: index,
                    reversed: reversed,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              skip(left: false),
            ],
          ),
        ],
      ),
    );
  }
}

/// The open chapter; opens the chapter list.
class _ChapterButton extends StatelessWidget {
  const _ChapterButton({required this.child, required this.onPress});

  final Widget child;
  final VoidCallback onPress;

  @override
  Widget build(BuildContext context) => ReaderButton(
    variant: .secondary,
    height: ReaderControlSize.touch,
    onPress: onPress,
    icon: const Icon(FLucideIcons.tableOfContents, size: 18),
    suffix: const Icon(FLucideIcons.chevronsUpDown, size: 16),
    child: child,
  );
}
