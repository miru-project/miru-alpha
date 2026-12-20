import 'package:forui/forui.dart';
// Debug-only: initialize the marionette binding so the marionette CLI / MCP
// can drive AND screenshot the catalog. Must run before any other plugin
// touches WidgetsBinding (see marionette_binding.dart). Kept out of release
// builds by the dev_dependency gate.
// ignore: depend_on_referenced_packages
import 'package:marionette_flutter/marionette_flutter.dart';
// ignore: depend_on_referenced_packages
import 'package:marionette_logging/marionette_logging.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:widgetbook/widgetbook.dart';

import 'catalog_image_proxy.dart';
import 'story_switcher.dart';
import 'use_cases/catalog_layout_scope.dart';
import 'use_cases/core/components.dart';
import 'use_cases/downloads/downloads_folder.dart';
import 'use_cases/core_tests/core_tests_folder.dart';
import 'use_cases/home/home_folder.dart';
import 'use_cases/library/library_folder.dart';
import 'use_cases/mobile_content/mobile_content_folder.dart';
import 'use_cases/app_pages/app_pages.dart';
import 'use_cases/prototyping/prototyping_folder.dart';
import 'use_cases/reader/reader_folder.dart';
import 'use_cases/search/search_folder.dart';
import 'use_cases/search/search_mockup.dart';
import 'use_cases/settings/settings_folder.dart';
import 'use_cases/watch_page/watch_page_folder.dart';

/// The use case the catalog opens on.
///
/// Written by the agent (via `scripts/wb.dart select`), read at startup and
/// on every story switch — a file rather than a Dart constant so a review
/// run can walk the stories without an edit + hot restart per state. The
/// [StorySwitcher] wrapper (story_switcher.dart) polls this file and
/// re-keys the catalog so it re-reads the route.
///
/// Empty or absent falls back to the navigation page. The path format is the
/// one `WidgetbookNode.path` builds: node names joined by `/`, lowercased,
/// spaces to dashes (`Settings` → `SettingsUpdateAlert` → `Downloading`).
///
/// ```sh
/// echo 'settings/settingsupdatealert/downloading-·-42%-+-progress-track' \
///   > /tmp/miru_wb_story
/// ```

void main() async {
  // Marionette binding first: it installs the marionette_flutter VM-service
  // extensions (elements, tap, SCREENSHOT). Must be the first WidgetsBinding
  // installed, so it runs before `ensureInitialized` touches the binding.
  // Debug-only — see the pubspec dev_dependency gate.
  MarionetteBinding.ensureInitialized(
    MarionetteConfiguration(logCollector: LoggingLogCollector()),
  );

  // `runApp` is what normally brings the binding up, and `rootBundle` needs it,
  // so the English table has to be loaded after this line and before the first
  // frame.
  WidgetsFlutterBinding.ensureInitialized();

  // The catalog registers none of the app's localizations delegates (its
  // MaterialApp is built inside the widgetbook package), so `.i18n` would
  // render raw keys. English is loaded up front and resolved without a
  // context — see I18nStatic.
  await I18nStatic.warmUp();
  // Covers in the mirrored screens load through ImageWidget → the app's core
  // proxy. No core runs here, so a loopback stand-in serves the picsum
  // placeholders those stories point at (see catalog_image_proxy.dart).
  await ensureCatalogImageProxy();
  runApp(const DesignSystemCatalog());
}

/// Miru's component catalog (Widgetbook workspace app).
///
/// A separate Flutter app depending on miru_alpha via a path dependency —
/// the root app's dependency graph (and therefore its release binaries)
/// never see widgetbook. Launch is human-owned like the main app
/// (rules.md #25): `cd widgetbook && flutter run -d linux`.
///
/// Folder layout: `Design system` holds the hand-curated primitive demos;
/// the mirrored folders (one per area of `test/ui/`) render the same widget
/// states the widget tests exercise — the tests stay the assertion gate,
/// the catalog is their browsable mirror (design.md §7).
class DesignSystemCatalog extends StatelessWidget {
  const DesignSystemCatalog({super.key});

  @override
  Widget build(BuildContext context) {
    // StorySwitcher wraps the whole catalog: it polls /tmp/miru_wb_story and
    // re-keys the widgetbook (re-reading initialRoute) whenever the agent
    // selects a new story — no relaunch, no sidebar tapping. See
    // story_switcher.dart.
    //
    // CatalogLayoutScope is the app's Ctrl+Shift+D twin: one provider holds
    // the catalog-wide breakpoint, the key handler flips it, and every frame
    // (phone and desktop) reads the same state — so a story switches between
    // mobile and desktop like the real app does, on the same key.
    return ProviderScope(
      child: CatalogLayoutScope(
        child: StorySwitcher(builder: (storyPath) => _catalog(storyPath)),
      ),
    );
  }

  Widget _catalog(String storyPath) {
    // A `preview:` marker on the selection switches the catalog to widgetbook's
    // frameless preview mode: the story renders alone, without the sidebar /
    // knobs / addon chrome. That is the surface a pixel comparison against a
    // design reference needs -- the chrome would otherwise cover the story and
    // the capture would be 1280x720 of catalog furniture.
    final isPreview = storyPath.startsWith('preview:');
    final barePath = isPreview
        ? storyPath.substring('preview:'.length)
        : storyPath;

    // A `chrome-off:` marker (Ctrl+Shift+W, catalog_layout_scope.dart) hides
    // the widgetbook scaffold while KEEPING the story-selection state: the
    // panels query param renders the workbench without the navigation and
    // addons/knobs columns. Unlike preview it is toggled live — the switcher
    // re-keys the catalog on the file change and the new instance boots
    // chrome-less on the same story.
    final isChromeOff = barePath.startsWith(chromeOffMarker);
    final routePath = isChromeOff
        ? barePath.substring(chromeOffMarker.length).trim()
        : barePath;

    return Widgetbook.material(
      initialRoute: routePath.isNotEmpty
          // Built through Uri, not string-concatenated: node names carry the
          // catalog's `·` separator, `%` and `+`, which would otherwise
          // truncate the query.
          ? Uri(
              path: '/',
              queryParameters: {
                'path': routePath,
                if (isPreview) 'preview': 'true',
                // An EMPTY `panels` value parses to an EMPTY set (see
                // AppRouteConfig.panels: ''.split(',') -> ['']), which
                // canShowPanel treats as "no panels" — the scaffold-less
                // surface. Absent keeps all panels.
                if (isChromeOff) 'panels': '',
              },
            ).toString()
          : '/',
      directories: [
        buildDesignSystemFolder(),
        buildCoreMirroredFolder(),
        buildHomeMirroredFolder(),
        buildSearchMirroredFolder(),
        buildSearchMockupFolder(),
        buildSettingsFolder(),
        buildWatchMirroredFolder(),
        buildReaderMirroredFolder(),
        buildMobileContentFolder(),
        buildDownloadsFolder(),
        buildLibraryMirroredFolder(),
        buildPrototypingFolder(),
        buildAppPagesFolder(),
      ],
      addons: [
        // Desktop-first viewport: the app-page stories and the mirrored
        // desktop surfaces need a MediaQuery wider than forui's `lg`
        // breakpoint (1536) or PlatformWidget routes them to the MOBILE
        // branch (round-4/5 layout bug). Phone stories carry their own
        // PhoneFrame and ignore this.
        ViewportAddon([
          const ViewportData(
            name: 'Desktop 1600×900',
            width: 1600,
            height: 900,
            pixelRatio: 1.0,
            platform: TargetPlatform.linux,
          ),
          ...Viewports.all,
        ]),
        AlignmentAddon(),
        ThemeAddon<FThemeData>(
          themes: miruThemeEntries(),
          // Pin the initial theme to LIGHT (the first entry) so every story
          // renders consistently light by default — the widgetbook was
          // defaulting to dark, which made phone stories look dark and
          // diverged from the real app (light). Dark stays a toggle.
          initialTheme: miruThemeEntries().first,
          themeBuilder: (context, theme, child) =>
              FTheme(data: theme, child: child),
        ),
      ],
      // TreeDumper sits inside WidgetbookState (via home) so the agent can
      // `list` every story path from /tmp/miru_wb_tree.json.
      home: const TreeDumper(child: SizedBox.shrink()),
    );
  }
}
