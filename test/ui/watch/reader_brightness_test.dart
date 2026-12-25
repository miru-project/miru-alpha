// The brightness setting speaks the phone's own percent and starts from it.
import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/model/index.dart';
import 'package:miru_alpha/provider/watch/manga_reader_provider.dart';
import 'package:miru_alpha/provider/watch/screen_brightness_provider.dart';
import 'package:miru_alpha/ui/features/watch/manga_reader/widget/reader_settings_sheet.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';
import 'package:miru_alpha/utils/theme/theme.dart';
import 'package:miru_alpha/utils/watch/screen_level.dart';

void main() {
  setUpAll(I18nStatic.warmUp);
  setUp(MiruSettings.seedDefaultsForTest);

  test('percent and level: there and back, dimmest is not off', () {
    for (var p = 0; p <= 100; p++) {
      expect(screenPercentOf(screenLevelOf(p, curved: true), curved: true), p);
      expect(
        screenPercentOf(screenLevelOf(p, curved: false), curved: false),
        p,
      );
    }
    expect(screenLevelOf(0, curved: true), closeTo(1 / 255, 1e-9));
    expect(screenLevelOf(100, curved: true), closeTo(1, 1e-3));
    // the old lowest setting, on the phone's scale
    expect(screenPercentOf(0.2, curved: true), 69);
  });

  testWidgets('auto shows the phone, manual starts there', (tester) async {
    tester.view
      ..physicalSize = const Size(390, 1200)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        systemBrightnessProvider.overrideWith((_) => Stream.value(37)),
      ],
    );
    addTearDown(container.dispose);
    container.listen(mangaReaderProvider, (_, _) {});
    container
        .read(mangaReaderProvider.notifier)
        .open(groupIndex: 0, episodeIndex: 0, totalPage: 8);
    MangaReaderState state() => container.read(mangaReaderProvider);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          builder: (_, child) => FTheme(
            data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
            child: child!,
          ),
          home: Builder(
            builder: (context) => Center(
              child: GestureDetector(
                onTap: () => showReaderSettingsSheet(
                  context,
                  mangaProvider: mangaReaderProvider,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.tap(find.text('open'));
    await settle();
    expect(state().brightnessMode, MangaBrightnessMode.auto);
    expect(find.text('37%'), findsOneWidget);

    await tester.tap(find.text('Manual'));
    await settle();
    expect(state().brightnessMode, MangaBrightnessMode.manual);
    expect(state().brightness, 37);
    expect(find.text('37%'), findsOneWidget);

    // down to the very end
    final slider = tester.getRect(find.byType(FSlider).first);
    await tester.dragFrom(
      Offset(slider.left + slider.width * 0.37, slider.top + 14),
      const Offset(-300, 0),
    );
    await settle();
    expect(state().brightness, 0);
  });
}
