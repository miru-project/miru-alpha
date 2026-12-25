import 'package:flutter_test/flutter_test.dart';
import 'package:forui/forui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:miru_alpha/miru_core/proto/proto.dart' as proto;
import 'package:miru_alpha/model/extension_meta_data.dart';
import 'package:miru_alpha/model/model.dart';
import 'package:miru_alpha/provider/download/episode_download_provider.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_actions.dart';
import 'package:miru_alpha/ui/features/detail/widget/episode/episode_download_button.dart';
import 'package:miru_alpha/utils/store/miru_settings.dart';

/// The download button sits in a tile of an FTileGroup, whose group
/// recognizer owns presses: a tap OR a held press on the button must never
/// fire the row's onPress (the row opens the episode).
void main() {
  final target = EpisodeDownloadTarget(
    meta: ExtensionMeta(
      name: 'm',
      version: '1',
      author: 't',
      license: 'MIT',
      lang: 'en',
      packageName: 'pkg',
      webSite: '',
      tags: const [],
      api: 'v2',
      type: ExtensionType.bangumi,
    ),
    detailTitle: 'Show',
    groupTitle: 'S1',
    detailUrl: 'detail',
    episode: ExtensionEpisode(name: 'Episode 1', url: 'ep1'),
  );

  Future<int Function()> pump(WidgetTester tester) async {
    MiruSettings.seedDefaultsForTest();
    var rowPresses = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          episodeDownloadProvider(target.ref).overrideWithValue(
            EpisodeDownload(
              EpisodeDownloadPhase.downloaded,
              saved: proto.Download()..id = 1,
            ),
          ),
        ],
        child: MaterialApp(
          home: FTheme(
            data: FThemeData(touch: true, colors: FColors.neutralLight),
            child: Scaffold(
              body: FTileGroup(
                style: episodeTileGroupStyle,
                children: [
                  FTile(
                    title: const Text('Episode 1'),
                    onPress: () => rowPresses++,
                    suffix: EpisodeDownloadButton(target: target),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return () => rowPresses;
  }

  testWidgets('tap on the button does not open the row', (tester) async {
    final presses = await pump(tester);
    await tester.tap(find.byType(EpisodeDownloadButton));
    await tester.pumpAndSettle();
    expect(presses(), 0);
    expect(find.text('detail.dl_remove'), findsOneWidget, reason: 'menu opens');
  });

  testWidgets('held press on the button does not open the row', (tester) async {
    final presses = await pump(tester);
    await tester.longPress(find.byType(EpisodeDownloadButton));
    await tester.pump(const Duration(seconds: 2)); // tooltip timer
    await tester.pumpAndSettle();
    expect(presses(), 0);
  });

  testWidgets('finger drifting off the button does not open the row', (
    tester,
  ) async {
    final presses = await pump(tester);
    final g = await tester.startGesture(
      tester.getCenter(find.byType(EpisodeDownloadButton)),
    );
    await tester.pump(const Duration(milliseconds: 80));
    await g.moveBy(const Offset(-40, 0));
    await tester.pump(const Duration(milliseconds: 80));
    await g.up();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(presses(), 0);
  });

  testWidgets('the row itself still opens', (tester) async {
    final presses = await pump(tester);
    await tester.tap(find.text('Episode 1'));
    await tester.pumpAndSettle();
    expect(presses(), 1);
  });
}
