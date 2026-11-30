/// Mobile CONTENT-page stories — novel reader.
///
/// Three stories, one per state, all mounting the shipping `/watch` page for
/// fiction content: the loading page, the failed-request page, and the loaded
/// chapter. The content story also chains the next chapter with a held fetch,
/// so the reader's own junction tile (its chapter-loading state) is on screen.
library;

import 'package:widgetbook/widgetbook.dart';

import 'mobile_page_harness.dart';

WidgetbookComponent buildMobileNovelPageComponent() => WidgetbookComponent(
  name: 'Mobile novel · page (app)',
  useCases: mobilePageUseCases(
    subject: 'The Lantern Keeper',
    params: novelParams,
    content: novelContent,
    page: watchEntry,
    errorFor: (_) =>
        StateError('extension bridge: fiction watch call failed (chapter 1)'),
    seed: (container) =>
        seedNovelLoadingChapter(container, PendingChapterFetcher()),
  ),
);
