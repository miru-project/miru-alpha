import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/ui/core/widget/miru_dialog.dart';
import 'package:miru_alpha/ui/features/setting/widget/settings_slider_tile.dart';
import 'package:miru_alpha/utils/core/i18n.dart';
import 'package:miru_alpha/utils/theme/theme.dart';

void main() {
  setUpAll(() async {
    await I18nStatic.warmUp();
  });

  testWidgets('mobile tile shows its title and subtitle before it is opened', (
    tester,
  ) async {
    await tester.pumpWidget(
      FTheme(
        data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
        child: const MaterialApp(
          home: Scaffold(
            body: SettingsSliderTile(
              isMobileLayout: true,
              title: 'settings.player.subtitle_delay.name',
              subtitle: 'settings.player.subtitle_delay.information',
              value: 0.5,
              onChanged: _ignoreValue,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final title = find.text('Delay');
    final subtitle = find.text('Shift the cues against the video, in seconds');

    expect(title, findsOneWidget);
    expect(subtitle, findsOneWidget);
    expect(tester.getSize(title).width, greaterThan(0));
    expect(tester.getSize(subtitle).width, greaterThan(0));
  });

  testWidgets('desktop tile keeps its readout aligned to the right', (
    tester,
  ) async {
    await tester.pumpWidget(
      FTheme(
        data: ThemeUtils.resolveDarkTheme('zinc', 'none').desktop,
        child: const MaterialApp(
          home: Scaffold(
            body: SettingsSliderTile(
              title: 'settings.player.subtitle_delay.name',
              subtitle: 'settings.player.subtitle_delay.information',
              value: 0.5,
              onChanged: _ignoreValue,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final tileRight = tester.getRect(find.byType(SettingsSliderTile)).right;
    final readoutRight = tester.getRect(find.text('50%')).right;

    expect(readoutRight, greaterThan(tileRight - 40));
    expect(readoutRight, lessThanOrEqualTo(tileRight));
  });

  testWidgets('slider editor accepts a drag and updates its readout', (
    tester,
  ) async {
    final changes = <double>[];
    await tester.pumpWidget(
      FTheme(
        data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
        child: MaterialApp(
          home: Scaffold(
            body: SettingsSliderTile(
              isMobileLayout: true,
              title: 'settings.player.subtitle_delay.name',
              subtitle: 'settings.player.subtitle_delay.information',
              value: 0.5,
              stepPercentage: 0.01,
              onChanged: changes.add,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Delay'));
    await tester.pumpAndSettle();

    final slider = find.byType(FSlider);
    expect(slider, findsOneWidget);

    final rect = tester.getRect(slider);
    await tester.dragFrom(
      Offset(rect.left + rect.width * 0.5, rect.center.dy),
      Offset(rect.width * 0.25, 0),
    );
    await tester.pump();

    expect(changes, isNotEmpty);
    expect(changes.last, isNot(0.5));
    // The dialog's readout must follow the drag, not stay parked on the
    // initial 50% the tile was built with.
    expect(
      find.descendant(of: find.byType(MiruDialog), matching: find.text('50%')),
      findsNothing,
    );
  });

  testWidgets('slider is disabled on touch when enabled is false', (
    tester,
  ) async {
    await tester.pumpWidget(
      FTheme(
        data: ThemeUtils.resolveDarkTheme('zinc', 'none').touch,
        child: MaterialApp(
          home: Scaffold(
            body: SettingsSliderTile(
              isMobileLayout: true,
              title: 'settings.player.subtitle_delay.name',
              subtitle: 'settings.player.subtitle_delay.information',
              value: 0.5,
              stepPercentage: 0.01,
              enabled: false,
              onChanged: (_) =>
                  fail('a disabled slider must not report changes'),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Delay'));
    await tester.pumpAndSettle();

    expect(find.byType(FSlider), findsNothing);
  });
}

void _ignoreValue(double value) {}
