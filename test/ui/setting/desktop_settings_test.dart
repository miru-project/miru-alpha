// Desktop settings: the phone's sections and names beside one pane, whole
// rows as targets, nothing lost against the phone.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/model/setting_items.dart';
import 'package:miru_alpha/provider/download_provider.dart';
import 'package:miru_alpha/provider/setting_page_provider.dart';
import 'package:miru_alpha/ui/core/index.dart';
import 'package:miru_alpha/ui/features/setting/settings_dialog.dart';
import 'package:miru_alpha/ui/features/setting/settings_page.dart';
import 'package:miru_alpha/ui/features/setting/views/desktop_settings_view.dart';
import 'package:miru_alpha/ui/features/setting/widget/removable_tile.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_sections.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/setting_dir_index.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

class _InertDownloads extends DownloadNotifier {
  @override
  AsyncValue<DownloadState> build() => AsyncData(DownloadState());
}

void main() {
  setUpAll(I18nStatic.warmUp);
  setUp(MiruSettings.seedDefaultsForTest);

  Future<void> pump(
    WidgetTester tester, {
    SideBarName? route,
    SideBarName section = .general,
    Size size = const Size(1280, 860),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: route == null ? '/' : '/settings/general/${route.name}',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => Center(
            child: FButton(
              onPress: () => showSettingsDialog(context, section: section),
              child: const Text('open'),
            ),
          ),
        ),
        GoRoute(path: '/license', builder: (_, _) => const Text('licences')),
        GoRoute(
          path: '/settings/general',
          builder: (_, _) => const SettingPage(selected: .general),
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
        overrides: [
          extensionRepoProvider.overrideWith(
            (ref) async => [
              RepoConfig(id: 1, name: 'Official', link: 'https://a.b/i.json'),
            ],
          ),
          downloadProvider.overrideWith(_InertDownloads.new),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (_, child) => FTheme(
            data: ThemeUtils.resolveDarkTheme('neutral', 'none').desktop,
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    if (route != null) return;
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Finder nav(SideBarName name) => find.descendant(
    of: find.byType(FSidebarItem),
    matching: find.text(name.title.i18n),
  );
  Finder row(String key) => find.text(key.i18n);

  testWidgets('every section opens under its own name, no raw keys', (
    tester,
  ) async {
    await pump(tester);
    for (final name in SideBarName.values) {
      await tester.tap(nav(name));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name.name);
      expect(
        find.descendant(
          of: find.byType(SettingsSectionBody),
          matching: find.text(name.title.i18n),
        ),
        findsWidgets,
        reason: name.name,
      );
      expect(find.textContaining('settings.'), findsNothing);
    }
  });

  testWidgets('general, appearance and player keep their rows', (tester) async {
    await pump(tester);
    for (final (name, rows) in [
      (
        SideBarName.general,
        [
          'settings.labels.language.name',
          'settings.labels.tmdb_api_key.name',
          'settings.labels.allow_nsfw.name',
          'settings.update.check_now',
          'settings.labels.auto_update.name',
          'common.licenses',
        ],
      ),
      (
        SideBarName.appearance,
        [
          'settings.labels.theme.name',
          'settings.labels.base_color.name',
          'settings.labels.primary_color.name',
          'settings.labels.show_page_number.name',
        ],
      ),
      (
        SideBarName.player,
        [
          'settings.player.seek_step.name',
          'settings.player.seek_feedback.name',
        ],
      ),
    ]) {
      await tester.tap(nav(name));
      await tester.pumpAndSettle();
      for (final key in rows) {
        expect(row(key), findsOneWidget, reason: key);
      }
    }
    // the phone's watch page only
    expect(row('settings.player.pip.name'), findsNothing);
  });

  testWidgets('a click anywhere on a switch row flips it, once', (
    tester,
  ) async {
    bool on() => MiruSettings.getSettingSync<bool>(SettingKey.enableNSFW);
    await pump(tester);
    final before = on();
    await tester.tap(row('settings.labels.allow_nsfw.name'));
    await tester.pumpAndSettle();
    expect(on(), !before);

    final tile = find.ancestor(
      of: row('settings.labels.allow_nsfw.name'),
      matching: find.byType(SettingsToggleTile),
    );
    await tester.tapAt(
      tester.getCenter(
        find.descendant(of: tile, matching: find.byType(FSwitch)),
      ),
    );
    await tester.pumpAndSettle();
    expect(on(), before);
  });

  testWidgets('a picker row opens its menu and stores the pick', (
    tester,
  ) async {
    await pump(tester, section: .player);
    await tester.tap(row('settings.player.seek_step.name'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('30'));
    await tester.pumpAndSettle();
    expect(MiruSettings.getSettingSync<int>(SettingKey.playerSeekStep), 30);
    expect(find.text('30'), findsOneWidget);
  });

  testWidgets('the open dialog takes a new theme at once', (tester) async {
    await pump(tester, section: .appearance);
    Brightness shown() =>
        FTheme.of(tester.element(find.byType(DesktopSettingsView)))
            .colors
            .brightness;
    for (final (label, want) in [
      ('settings.labels.light', Brightness.light),
      ('settings.labels.dark', Brightness.dark),
    ]) {
      await tester.tap(row('settings.labels.theme.name'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label.i18n).last);
      await tester.pumpAndSettle();
      expect(shown(), want);
    }
  });

  testWidgets('proxy: a click uses it, removing the used one clears it', (
    tester,
  ) async {
    MiruSettings.seedDefaultsForTest({
      SettingKey.proxyList: '{http://10.0.0.2:3000, socks5://127.0.0.1:1080}',
      SettingKey.proxy: 'http://10.0.0.2:3000',
    });
    String used() => MiruSettings.getSettingSync<String>(SettingKey.proxy);
    await pump(tester, section: .proxy);
    await tester.tap(find.text('127.0.0.1:1080'));
    await tester.pumpAndSettle();
    expect(used(), 'socks5://127.0.0.1:1080');

    final tile = find.ancestor(
      of: find.text('127.0.0.1:1080'),
      matching: find.byType(RemovableTile),
    );
    await tester.tap(find.descendant(of: tile, matching: find.byType(FButton)));
    await tester.pumpAndSettle();
    // asked first
    expect(used(), 'socks5://127.0.0.1:1080');
    await tester.tap(find.text('common.remove'.i18n));
    await tester.pumpAndSettle();
    expect(used(), '');
    expect(find.text('127.0.0.1:1080'), findsNothing);
    expect(find.text('10.0.0.2:3000'), findsOneWidget);
  });

  testWidgets('typing in a field stores each edit, also back to the start', (
    tester,
  ) async {
    String key() => MiruSettings.getSettingSync<String>(SettingKey.tmdbKey);
    MiruSettings.seedDefaultsForTest({SettingKey.tmdbKey: 'abc'});
    await pump(tester);
    await tester.enterText(find.byType(EditableText), 'abcd');
    await tester.pump();
    expect(key(), 'abcd');
    await tester.enterText(find.byType(EditableText), 'abc');
    await tester.pump();
    expect(key(), 'abc');
  });

  testWidgets('a repository asks before it goes', (tester) async {
    await pump(tester, section: .extension);
    await tester.tap(
      find.descendant(
        of: find.byType(RemovableTile),
        matching: find.byType(FButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(
        'extension.repo.remove_confirm_with_name'.fill({'name': 'Official'}),
      ),
      findsOneWidget,
    );
  });

  testWidgets('resetting names what goes before it does', (tester) async {
    await pump(tester, section: .extension);
    await tester.tap(row('extension.repo.reset.name'));
    await tester.pumpAndSettle();
    expect(
      find.text('extension.repo.reset.remove'.fill({'names': 'Official'})),
      findsOneWidget,
    );
  });

  testWidgets('licences close the dialog, escape closes it too', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(row('common.licenses'));
    await tester.pumpAndSettle();
    expect(find.text('licences'), findsOneWidget);
    expect(find.byType(DesktopSettingsView), findsNothing);

    await pump(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(DesktopSettingsView), findsNothing);
  });

  testWidgets('a section route shows the desktop page, not the phone one', (
    tester,
  ) async {
    await pump(tester, route: .player);
    expect(find.byType(DesktopSettingsView), findsOneWidget);
    expect(row('settings.player.seek_feedback.name'), findsOneWidget);
    await tester.tap(nav(.general));
    await tester.pumpAndSettle();
    expect(row('settings.labels.language.name'), findsOneWidget);
  });

  testWidgets('fits a small window', (tester) async {
    await pump(tester, size: const Size(1030, 560));
    for (final name in SideBarName.values) {
      await tester.tap(nav(name));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: name.name);
    }
  });
}
