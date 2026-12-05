/// Catalog stories for the downloads hub: the landing screen with its
/// guardrails, running slots, up-next batches and the recent-offline preview.
///
/// The story mounts the app's REAL `MobileDownloadsHub` — the same class the
/// router mounts at `/home/download` — with only the download provider
/// overridden. The screen's own build method, the adapters that turn the
/// backend's proto rows into view models and the navigation callbacks all
/// run as they do in the app.
library;

import 'package:widgetbook/widgetbook.dart';

import 'downloads_story_host.dart';

WidgetbookComponent buildDownloadsHubComponent() {
  return WidgetbookComponent(
    name: 'DownloadsHubView',
    useCases: [
      WidgetbookUseCase(
        name: 'Default',
        builder: (context) =>
            downloadsStoryFrame(screen: downloadsHubScreen()),
      ),
      // The empty state: the same real screen with nothing in it.
      //
      // An empty downloads area is where the screen has the least to say
      // and the most to get right, so it has to be reviewable in the
      // catalog on its own — a bare "No active downloads" line in a card
      // is exactly the kind of design that needs a second look.
      WidgetbookUseCase(
        name: 'Empty',
        builder: (context) => downloadsHubEmptyFrame(),
      ),
    ],
  );
}
