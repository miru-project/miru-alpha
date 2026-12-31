// Backup page: the restore dialog says what it does and returns the choice.
import 'dart:async';
import 'dart:convert';

import 'package:fixnum/fixnum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/ui/features/setting/setting_backup.dart';
import 'package:miru_alpha/ui/features/setting/view_models/backup_view_model.dart';
import 'package:miru_alpha/ui/features/setting/widget/backup_restore_dialog.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

class _AfterRestore extends BackupViewModel {
  @override
  BackupState build() => (busy: false, undoTime: DateTime(2026, 12, 31, 9, 5));
}

void main() {
  setUpAll(() async {
    await I18nStatic.warmUp();
    // real glyph widths: the test font is far wider than the app's
    final manifest = jsonDecode(
      await rootBundle.loadString('FontManifest.json'),
    );
    for (final family in manifest as List) {
      final loader = FontLoader(family['family'] as String);
      for (final font in family['fonts'] as List) {
        loader.addFont(rootBundle.load(font['asset'] as String));
      }
      await loader.load();
    }
  });
  setUp(MiruSettings.seedDefaultsForTest);

  final info = proto.BackupInfo(
    createdAt: Int64(1798715995),
    favorites: 312,
    groups: 6,
    trackers: 48,
    history: 1840,
    repos: 2,
    hasLogins: true,
    packages: ['a', 'b'],
  );

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    bool touch = true,
    Size size = const Size(412, 916),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final theme = ThemeUtils.resolveDarkTheme('neutral', 'none');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [backupViewModelProvider.overrideWith(_AfterRestore.new)],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: FTheme(
              data: touch ? theme.touch : theme.desktop,
              child: child!,
            ),
          ),
          home: Builder(
            builder: (context) => ColoredBox(
              color: context.theme.colors.background,
              child: child,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<RestoreChoice?> Function() open(WidgetTester tester) {
    final future = showRestoreDialog(
      tester.element(find.byType(SettingBackup)),
      info,
    );
    return () => future;
  }

  testWidgets('everything is kept and restored unless changed', (tester) async {
    await pump(tester, const SettingBackup(isMobileLayout: true));
    final result = open(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('settings.backup.confirm'.i18n));
    await tester.pumpAndSettle();
    final choice = (await result())!;
    expect(choice.replace, isFalse);
    expect(choice.parts, (
      library: true,
      history: true,
      sources: true,
      settings: true,
    ));
  });

  testWidgets('a part can be left out, replacing is opt-in', (tester) async {
    await pump(tester, const SettingBackup(isMobileLayout: true));
    final result = open(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('settings.backup.settings'.i18n));
    await tester.tap(find.byType(FSwitch).last);
    await tester.pumpAndSettle();
    expect(
      find.text('settings.backup.replace_information'.i18n),
      findsOneWidget,
    );
    await tester.tap(find.text('settings.backup.confirm'.i18n));
    await tester.pumpAndSettle();
    final choice = (await result())!;
    expect(choice.replace, isTrue);
    expect(choice.parts.settings, isFalse);
    expect(choice.parts.library, isTrue);
  });

  testWidgets('fits 320 wide at 1.3x text', (tester) async {
    await pump(
      tester,
      const SettingBackup(isMobileLayout: true),
      size: const Size(320, 640),
      textScale: 1.3,
    );
    open(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('the folder row comes with a schedule', (tester) async {
    await pump(tester, const SettingBackup(isMobileLayout: true));
    await tester.tap(find.text('settings.backup.auto.name'.i18n));
    await tester.pumpAndSettle();
    final folder = find.text('settings.backup.auto.folder'.i18n);
    expect(folder, findsNothing);
    MiruSettings.seedDefaultsForTest({
      SettingKey.autoBackupInterval: 'weekly',
      SettingKey.autoBackupFolder: '/storage/emulated/0/Download/Miru',
    });
    MiruSettings.revision.value++;
    await tester.pumpAndSettle();
    expect(folder, findsOneWidget);
    expect(find.text('/storage/emulated/0/Download/Miru'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // Android is the test default; the desktop dialog lays its buttons out
  // differently
  testWidgets('opens and restores on desktop', (tester) async {
    await pump(
      tester,
      const SettingBackup(),
      touch: false,
      size: const Size(1280, 720),
    );
    final result = open(tester);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('settings.backup.confirm'.i18n));
    await tester.pumpAndSettle();
    expect((await result())!.parts.library, isTrue);

    unawaited(
      confirmUndoRestore(
        tester.element(find.byType(SettingBackup)),
        DateTime(2026),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('settings.backup.undo.confirm'.i18n), findsOneWidget);
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
