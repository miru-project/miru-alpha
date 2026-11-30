import 'package:widgetbook/widgetbook.dart';

import 'mobile_manga_page.dart';
import 'mobile_novel_page.dart';
import 'mobile_video_page.dart';

/// Mobile content pages, one component per media type, each browsed in its
/// three states: loading, error and content.
WidgetbookFolder buildMobileContentFolder() => WidgetbookFolder(
  name: 'Mobile content pages',
  children: [
    buildMobileMangaPageComponent(),
    buildMobileNovelPageComponent(),
    buildMobileVideoPageComponent(),
  ],
);
