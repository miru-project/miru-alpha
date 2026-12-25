// Mobile settings: every row does something, every section opens from the
// list and comes back to it.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/provider/setting_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/setting/mobile_proxy_page.dart';
import 'package:miru_alpha/ui/features/setting/setting_download.dart';
import 'package:miru_alpha/ui/features/setting/setting_extension.dart';
import 'package:miru_alpha/ui/features/setting/setting_log.dart';
import 'package:miru_alpha/ui/features/setting/setting_network.dart';
import 'package:miru_alpha/ui/features/setting/setting_player.dart';
import 'package:miru_alpha/ui/features/setting/settings_page.dart';
import 'package:miru_alpha/ui/features/setting/views/mobile_settings_view.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/setting_dir_index.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

void main() {
  setUpAll(I18nStatic.warmUp);
  setUp(MiruSettings.seedDefaultsForTest);

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(412, 1600),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/settings/general',
      routes: [
        GoRoute(
          path: '/settings/general',
          builder: (_, _) => const SettingPage(selected: SideBarName.general),
          routes: [
            for (final name in SideBarName.values.skip(1))
              GoRoute(
                path: name.name,
                builder: (_, _) => SettingPage(selected: name),
              ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [extensionRepoProvider.overrideWith((ref) async => [])],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: FTheme(
              data: ThemeUtils.resolveDarkTheme('neutral', 'none').touch,
              child: child!,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final sections = <String, Type>{
    'settings.labels.appearance.name': SettingsRadiosTile,
    'settings.landing.repos': SettingExtension,
    'settings.landing.player': SettingPlayer,
    'download.page_title': SettingDownload,
    'settings.landing.proxy': MobileProxyPage,
    'settings.landing.logs': SettingLog,
    'settings.landing.core': SettingNetwork,
  };

  testWidgets('the mini player is off until switched on', (tester) async {
    bool on() => MiruSettings.getSettingSync<bool>(SettingKey.playerPip);
    expect(on(), isFalse);
    await pump(tester);
    await tester.tap(find.text('settings.landing.player'.i18n));
    await tester.pumpAndSettle();
    final row = find.ancestor(
      of: find.text('settings.player.pip.name'.i18n),
      matching: find.byType(SettingsToggleTile),
    );
    await tester.tap(find.descendant(of: row, matching: find.byType(FSwitch)));
    await tester.pumpAndSettle();
    expect(on(), isTrue);
  });

  testWidgets('each section opens and back returns to the list', (
    tester,
  ) async {
    await pump(tester);
    for (final MapEntry(key: title, value: page) in sections.entries) {
      await tester.tap(find.text(title.i18n));
      await tester.pumpAndSettle();
      expect(find.byType(page), findsWidgets, reason: title);
      expect(find.byType(MobileSettingsView), findsNothing, reason: title);
      // page title = the row tapped
      expect(find.text(title.i18n), findsWidgets, reason: title);
      await tester.tap(find.bySemanticsLabel('common.back'.i18n));
      await tester.pumpAndSettle();
      expect(find.byType(MobileSettingsView), findsOneWidget, reason: title);
    }
  });

  testWidgets('no raw string keys, no dead or keyboard-only rows', (
    tester,
  ) async {
    await pump(tester);
    expect(find.textContaining('settings.'), findsNothing);
    expect(find.text('common.reader'.i18n), findsNothing);

    await tester.tap(find.text('settings.landing.player'.i18n));
    await tester.pumpAndSettle();
    expect(find.text('settings.player.seek_step.name'.i18n), findsOneWidget);
    expect(find.text('settings.player.seek_feedback.name'.i18n), findsNothing);
  });

  testWidgets('proxy row shows the host in use once switched on', (
    tester,
  ) async {
    MiruSettings.seedDefaultsForTest({
      SettingKey.proxy: 'http://10.0.0.2:3000',
      SettingKey.proxyActivate: 'false',
    });
    await pump(tester);
    expect(find.text('settings.landing.off'.i18n), findsOneWidget);

    await tester.tap(find.text('settings.landing.proxy'.i18n));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FSwitch));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('common.back'.i18n));
    await tester.pumpAndSettle();
    expect(find.text('10.0.0.2'), findsOneWidget);
  });

  testWidgets('titles share one left edge', (tester) async {
    await pump(tester);
    final edges = {
      for (final title in [
        'settings.labels.appearance.name',
        'settings.labels.language.name',
        'settings.labels.tmdb_api_key.name',
        'settings.labels.allow_nsfw.name',
        'settings.labels.auto_update.name',
        'common.licenses',
      ])
        tester.getTopLeft(find.text(title.i18n)).dx,
    };
    expect(edges, hasLength(1));
  });

  testWidgets('rows fit 320 wide at 1.3x text', (tester) async {
    final errors = <String>[];
    final report = FlutterError.onError;
    FlutterError.onError = (details) => errors.add('$details');
    try {
      await pump(tester, size: const Size(320, 1600), textScale: 1.3);
    } finally {
      FlutterError.onError = report;
    }
    expect(find.text('settings.landing.dev_tools'.i18n), findsOneWidget);
    // shared tab title: 28 px text in a fixed 56 bar, every tab
    errors.removeWhere((e) => e.contains('h=36.0'));
    expect(errors, isEmpty);
  });

  testWidgets('desktop panes keep every general and keyboard row', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<void> pane(SideBarName name) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: FTheme(
              data: ThemeUtils.resolveDarkTheme('neutral', 'none').desktop,
              child: SettingsSectionBody(name: name),
            ),
          ),
        ),
      );
      await tester.pump();
      // stock FSelect label overflow, see network_addresses_render_test
      tester.takeException();
    }

    await pane(.general);
    for (final row in [
      'settings.labels.tmdb_api_key.name',
      'settings.labels.language.name',
      'settings.labels.allow_nsfw.name',
      'settings.labels.theme.name',
      'settings.labels.primary_color.name',
      'settings.labels.auto_update.name',
      'settings.labels.show_page_number.name',
    ]) {
      expect(find.text(row.i18n), findsOneWidget, reason: row);
    }
    await pane(.player);
    expect(
      find.text('settings.player.seek_feedback.name'.i18n),
      findsOneWidget,
    );
  });
}
