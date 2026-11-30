/// Mobile CONTENT-page stories — manga reader.
///
/// Three stories, one per state, all mounting the shipping `/watch` page for
/// manga content: the loading page, the failed-request page, and the loaded
/// chapter. The content story also chains the next chapter with a held fetch,
/// so the reader's own chapter-loading tile is on screen — the state a reader
/// sees a moment after scrolling off the chapter's last page.
library;

import 'package:widgetbook/widgetbook.dart';

import 'mobile_page_harness.dart';

WidgetbookComponent buildMobileMangaPageComponent() => WidgetbookComponent(
  name: 'Mobile manga · page (app)',
  useCases: mobilePageUseCases(
    subject: 'The Shadow Gate',
    params: mangaParams,
    content: mangaContent,
    page: watchEntry,
    errorFor: (_) =>
        StateError('extension bridge: manga watch call failed (chapter 1)'),
    seed: (container) =>
        seedMangaLoadingChapter(container, PendingChapterFetcher()),
  ),
);
