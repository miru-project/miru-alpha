/// Mobile CONTENT-page stories — video player.
///
/// Three stories, one per state, all mounting the shipping `MobileWatchPage`
/// (the portrait page the `/watch` route shows for bangumi content): the
/// resolving page, the failed-request page, and the loaded page — the last one
/// playing the public HLS test stream the repo's own download e2e test pins, so
/// the shipping player — resolve, variant collapse, quality map, mdk playback —
/// runs untouched on a catalog canvas.
library;

import 'package:widgetbook/widgetbook.dart';

import 'mobile_page_harness.dart';

WidgetbookComponent buildMobileVideoPageComponent() => WidgetbookComponent(
  name: 'Mobile video · page (app)',
  useCases: mobilePageUseCases(
    subject: 'Daemons of the Shadow Realm',
    params: videoParams,
    content: videoContent,
    page: watchEntry,
    errorFor: (_) =>
        StateError('extension bridge: bangumi watch call failed (episode 1)'),
  ),
);
