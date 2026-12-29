/// Desktop Downloads: the app's own page over the fixture state.
library;

import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/provider/application_controller_provider.dart';
import 'package:miru_alpha/provider/download/download_sizes_provider.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/ui/features/download/desktop/desktop_downloads_page.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/miru_themes.dart';
import 'package:widgetbook/widgetbook.dart';

import 'downloads_proto_fixtures.dart';
import 'downloads_story_host.dart';

WidgetbookComponent buildDesktopDownloadsComponent() => WidgetbookComponent(
  name: 'DesktopDownloadsPage',
  useCases: [
    for (final dark in const [true, false])
      for (final tab in DownloadsTab.values)
        WidgetbookUseCase(
          name: '${tab.name} ${dark ? 'dark' : 'light'}',
          builder: (_) => _DesktopDownloads(
            key: ValueKey('$tab$dark'),
            dark: dark,
            tab: tab,
            entry: tab == DownloadsTab.queue
                ? 'Miruro|https://example.com/series/shangri-la-frontier'
                : null,
          ),
        ),
    WidgetbookUseCase(
      name: 'paused',
      builder: (_) => const _DesktopDownloads(
        dark: true,
        tab: DownloadsTab.queue,
        paused: true,
      ),
    ),
    WidgetbookUseCase(
      name: 'narrow',
      builder: (_) => const _DesktopDownloads(
        dark: true,
        tab: DownloadsTab.queue,
        width: 700,
      ),
    ),
    WidgetbookUseCase(
      name: 'empty',
      builder: (_) => const _DesktopDownloads(dark: true, empty: true),
    ),
  ],
);

class _DesktopDownloads extends StatefulWidget {
  const _DesktopDownloads({
    super.key,
    required this.dark,
    this.tab,
    this.entry,
    this.width = 1600,
    this.paused = false,
    this.empty = false,
  });

  final bool dark;
  final DownloadsTab? tab;
  final String? entry;
  final double width;
  final bool empty;

  /// Everything on hold: the quietest the queue gets.
  final bool paused;

  @override
  State<_DesktopDownloads> createState() => _DesktopDownloadsState();
}

class _DesktopDownloadsState extends State<_DesktopDownloads> {
  late final _router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) =>
            DesktopDownloadsPage(tab: widget.tab, entry: widget.entry),
      ),
    ],
  );

  @override
  void initState() {
    super.initState();
    MiruSettings.seedDefaultsForTest();
  }

  DownloadState _state() {
    final state = downloadStateFixture();
    if (!widget.paused) return state;
    return state.copyWith(
      rates: const {},
      active: [
        for (final t in state.active.take(5))
          t.deepCopy()
            ..status = proto.DownloadStatus.PAUSED
            ..progress = 0,
      ],
    );
  }

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme =
        (widget.dark ? MiruThemes.zinc.dark : MiruThemes.zinc.light).desktop;
    return ProviderScope(
      overrides: [
        applicationControllerProvider.overrideWith(
          () => _AppTheme(theme, dark: widget.dark),
        ),
        downloadProvider.overrideWith(
          () => FakeDownloadNotifier(
            widget.empty ? emptyDownloadStateFixture() : _state(),
          ),
        ),
        downloadSizesProvider.overrideWith(
          () => FakeDownloadSizesNotifier(
            widget.empty ? emptyDownloadSizesFixture() : downloadSizesFixture(),
          ),
        ),
      ],
      child: Center(
        child: SizedBox(
          width: widget.width,
          child: MaterialApp.router(
            routerConfig: _router,
            debugShowCheckedModeBanner: false,
            builder: (context, child) => FTheme(
              data: theme,
              child: ColoredBox(
                color: theme.colors.background,
                child: FToaster(child: child!),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// MiruScaffold reads its theme from here.
class _AppTheme extends ApplicationController {
  _AppTheme(this.theme, {required this.dark});

  final FThemeData theme;
  final bool dark;

  @override
  ApplicationState build() => ApplicationState(
    themeText: dark ? 'dark' : 'light',
    baseColor: 'zinc',
    primaryColor: 'none',
    themeData: theme,
    themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    language: 'en',
  );
}
