/// The new downloads screens: hub, full queue, offline library and one
/// offline series detail, browsed over fixture data exactly the way the
/// design reference lays them out.
///
/// These mount the shipping views from `lib/`, so a story is the same code
/// path the live route will take — no throwaway duplicate to drift.
library;

import 'package:widgetbook/widgetbook.dart';

import 'desktop_downloads_use_cases.dart';
import 'downloads_hub_use_cases.dart';
import 'full_queue_use_cases.dart';
import 'offline_library_use_cases.dart';
import 'offline_series_use_cases.dart';

WidgetbookFolder buildDownloadsFolder() {
  return WidgetbookFolder(
    name: 'Downloads screens',
    children: [
      buildDesktopDownloadsComponent(),
      buildDownloadsHubComponent(),
      buildFullQueueComponent(),
      buildOfflineLibraryComponent(),
      buildOfflineSeriesComponent(),
    ],
  );
}
