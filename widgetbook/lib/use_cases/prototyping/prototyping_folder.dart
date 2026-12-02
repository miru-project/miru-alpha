import 'package:widgetbook/widgetbook.dart';

import 'download_bottom_sheets.dart';
import 'update_flow.dart';

/// The prototyping folder: knob-driven explorations, not assertions.
///
/// The update flow still lives here (its dialogs ARE the app's own). The
/// fixture-built search/extension page prototypes were retired when the
/// catalog started mounting the app's real pages instead — see the
/// `App pages` folder, whose stories drive `SearchView` and
/// `ExtensionDesktopView` over seeded provider overrides. Nothing in this
/// folder is covered by a widget test, so it must never be the only place a
/// state exists.
WidgetbookFolder buildPrototypingFolder() {
  return WidgetbookFolder(
    name: 'Prototyping',
    children: [updateFlowComponent(), buildDownloadSheetComponent()],
  );
}
