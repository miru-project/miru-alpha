/// Catalog stories for the offline library: everything saved on disk, with
/// the searchable extension picker and the sort cycle.
///
/// The story mounts the app's REAL `MobileOfflineLibrary` — the same class
/// the router mounts at `/home/download/library` — with only the download
/// and size providers overridden. The entries the screen shows are built by
/// the app's own adapter from the fixture's proto rows, so the catalog shows
/// what the shipping screen shows.
library;

import 'package:widgetbook/widgetbook.dart';

import 'downloads_story_host.dart';

WidgetbookComponent buildOfflineLibraryComponent() {
  return WidgetbookComponent(
    name: 'OfflineLibraryView',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) =>
            downloadsStoryFrame(screen: offlineLibraryScreen()),
      ),
    ],
  );
}
