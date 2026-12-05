/// Catalog stories for the offline series detail: per-episode states, the
/// switch-source retry path, drag reorder of queued units and clean-watched.
///
/// The story mounts the app's REAL `MobileOfflineSeries` — the same class
/// the router mounts at `/home/download/library/series` — with only the
/// download provider overridden. The rows come from the screen's own
/// per-series query against the fixture, and the summary is built by the
/// app's own adapter, so the catalog shows what the shipping screen shows.
library;

import 'package:widgetbook/widgetbook.dart';

import 'downloads_story_host.dart';

WidgetbookComponent buildOfflineSeriesComponent() {
  return WidgetbookComponent(
    name: 'OfflineSeriesView',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) =>
            downloadsStoryFrame(screen: offlineSeriesScreen()),
      ),
    ],
  );
}
