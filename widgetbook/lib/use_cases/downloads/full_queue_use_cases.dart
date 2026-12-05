/// Catalog stories for the Full Queue screen: the drill-down behind the
/// hub's Up Next preview, grouped by series with samples one tap deeper.
///
/// The story mounts the app's REAL `MobileFullQueue` — the same class the
/// router mounts at `/home/download/queue` — with only the download
/// provider overridden. The batch list the screen shows is built by the
/// app's own adapter from the fixture's proto rows, so the catalog shows
/// what the shipping screen shows.
library;

import 'package:widgetbook/widgetbook.dart';

import 'downloads_story_host.dart';

WidgetbookComponent buildFullQueueComponent() {
  return WidgetbookComponent(
    name: 'FullQueueView',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) =>
            downloadsStoryFrame(screen: fullQueueScreen()),
      ),
    ],
  );
}
